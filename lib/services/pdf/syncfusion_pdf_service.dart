import 'dart:io';
import 'dart:ui';
import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:image/image.dart' as img;
import 'package:printing/printing.dart';
import 'package:archive/archive.dart';

import 'pdf_models.dart';
import 'pdf_service.dart';
import 'pdf_service_exception.dart';
import 'libreoffice_pdf_to_word_backend.dart';
import 'lossy_compress_service.dart';

typedef _PdfRasterProvider = Stream<Uint8List> Function(Uint8List bytes, double dpi);

class SyncfusionPdfService implements PdfService {
  final _PdfRasterProvider _rasterProvider;

  SyncfusionPdfService({_PdfRasterProvider? rasterProvider})
      : _rasterProvider = rasterProvider ?? ((bytes, dpi) => Printing.raster(bytes, dpi: dpi).asyncMap((r) => r.toPng()));
  @override
  Future<PdfDocumentInfo> getInfo(String filePath) async {
    _ensureFileExists(filePath);
    final bytes = await File(filePath).readAsBytes();
    try {
      final document = PdfDocument(inputBytes: bytes);
      return PdfDocumentInfo(
        path: filePath,
        pageCount: document.pages.count,
        fileSizeBytes: bytes.length,
        isEncrypted: false,
      );
    } on Exception catch (e) {
      final mapped = _mapGenericException(e, filePath);
      if (mapped is PdfEncryptedException) {
        return PdfDocumentInfo(
          path: filePath,
          pageCount: 0,
          fileSizeBytes: bytes.length,
          isEncrypted: true,
        );
      }
      throw mapped;
    }
  }

  @override
  Future<PdfOperationResult> merge(MergeRequest request) async {
    request.validate();
    final stopwatch = Stopwatch()..start();
    for (final path in request.inputPaths) {
      _ensureFileExists(path);
    }

    PdfDocument? merged;
    final opened = <PdfDocument>[];
    try {
      merged = PdfDocument();
      var totalPages = 0;
      for (final path in request.inputPaths) {
        final bytes = await File(path).readAsBytes();
        final doc = PdfDocument(inputBytes: bytes);
        opened.add(doc);
        for (var i = 0; i < doc.pages.count; i++) {
          final sourcePage = doc.pages[i];
          final template = sourcePage.createTemplate();
          final size = sourcePage.size;
          final isLandscape = size.width > size.height;
          final section = merged.sections!.add();
          section.pageSettings.margins.all = 0;
          section.pageSettings.size = size;
          section.pageSettings.orientation = isLandscape ? PdfPageOrientation.landscape : PdfPageOrientation.portrait;
          section.pageSettings.rotate = sourcePage.rotation;
          final newPage = section.pages.add();
          newPage.graphics.drawPdfTemplate(template, Offset.zero, size);
          totalPages++;
        }
      }
      if (merged.pages.count > totalPages) { try { merged.pages.removeAt(0); } catch (_) {} }
      _removeLeadingBlankPageIfPresent(merged, expectedMin: 1);

      final outBytes = await merged.save();
      await _writeBytes(request.outputPath, outBytes);
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.merge,
        outputPaths: [request.outputPath],
        outputPageCount: merged.pages.count,
        outputBytes: outBytes.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPaths.first);
    } finally {
      for (final doc in opened) {
        doc.dispose();
      }
      merged?.dispose();
    }
  }

  @override
  Future<PdfOperationResult> split(SplitRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final sourceBytes = await File(request.inputPath).readAsBytes();
    PdfDocument? source;
    final outputs = <String>[];
    try {
      source = PdfDocument(inputBytes: sourceBytes);
      final pageCount = source.pages.count;
      final outDir = Directory(request.outputDir);
      if (!outDir.existsSync()) {
        outDir.createSync(recursive: true);
      }
      final base =
          request.fileNamePrefix ??
          _baseNameWithoutExtension(request.inputPath);

      for (var idx = 0; idx < request.ranges.length; idx++) {
        final range = request.ranges[idx];
        if (range.end > pageCount) {
          throw PdfInvalidInputException(
            'Rentang halaman melebihi jumlah halaman dokumen.',
            details: 'range=${range.start}-${range.end}, pageCount=$pageCount',
          );
        }
        final target = PdfDocument();
        for (var p = range.start; p <= range.end; p++) {
          final sourcePage = source.pages[p - 1];
          final template = sourcePage.createTemplate();
          final size = sourcePage.size;
          final isLandscape = size.width > size.height;
          final section = target.sections!.add();
          section.pageSettings.margins.all = 0;
          section.pageSettings.size = size;
          section.pageSettings.orientation =
              isLandscape ? PdfPageOrientation.landscape : PdfPageOrientation.portrait;
          section.pageSettings.rotate = sourcePage.rotation;
          final newPage = section.pages.add();
          newPage.graphics.drawPdfTemplate(
            template,
            Offset.zero,
            size,
          );
        }
        // Remove default page created by PdfDocument().
        final expected = range.end - range.start + 1;
        if (target.pages.count > expected) {
          try {
            target.pages.removeAt(0);
          } catch (_) {}
        }
        final bytes = await target.save();
        final outPath = _join(
          request.outputDir,
          '${base}_p${range.start}-${range.end}_${idx + 1}.pdf',
        );
        await _writeBytes(outPath, bytes);
        outputs.add(outPath);
        target.dispose();
      }
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.split,
        outputPaths: outputs,
        inputPageCount: pageCount,
        outputPageCount: request.ranges.fold<int>(
          0,
          (n, r) => n + (r.end - r.start + 1),
        ),
        inputBytes: sourceBytes.length,
        outputBytes: outputs.fold<int>(
          0,
          (n, path) => n + File(path).lengthSync(),
        ),
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    } finally {
      source?.dispose();
    }
  }

  @override
  Future<PdfOperationResult> rotate(RotateRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final bytes = await File(request.inputPath).readAsBytes();
    try {
      final document = PdfDocument(inputBytes: bytes);
      final count = document.pages.count;
      for (final rotation in request.rotations) {
        rotation.validate();
        if (rotation.pageNumber > count) {
          throw PdfInvalidInputException(
            'Nomor halaman rotasi di luar jangkauan.',
            details: 'page=${rotation.pageNumber}, pageCount=$count',
          );
        }
        final page = document.pages[rotation.pageNumber - 1];
        page.rotation = _mapRotation(page.rotation, rotation.angle);
      }
      final outBytes = await document.save();
      await _writeBytes(request.outputPath, outBytes);
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.reorder,
        outputPaths: [request.outputPath],
        inputPageCount: count,
        outputPageCount: count,
        inputBytes: bytes.length,
        outputBytes: outBytes.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    }
  }

  @override
  Future<PdfOperationResult> reorder(ReorderRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final bytes = await File(request.inputPath).readAsBytes();
    PdfDocument? source;
    PdfDocument? target;
    try {
      source = PdfDocument(inputBytes: bytes);
      final count = source.pages.count;
      _validateOrder(request.newOrder, count);
      target = PdfDocument();
      target.pageSettings.margins.all = 0;
      for (final pageNumber in request.newOrder) {
        final sourcePage = source.pages[pageNumber - 1];
        final template = sourcePage.createTemplate();
        final newPage = target.pages.add();
        newPage.graphics.drawPdfTemplate(template, Offset.zero, template.size);
      }
      _removeLeadingBlankPageIfPresent(
        target,
        expectedMin: request.newOrder.length,
      );
      final outBytes = await target.save();
      await _writeBytes(request.outputPath, outBytes);
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.reorder,
        outputPaths: [request.outputPath],
        inputPageCount: count,
        outputPageCount: request.newOrder.length,
        inputBytes: bytes.length,
        outputBytes: outBytes.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    } finally {
      source?.dispose();
      target?.dispose();
    }
  }

  @override
  Future<PdfOperationResult> compress(CompressRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final bytes = await File(request.inputPath).readAsBytes();
    try {
      final targetBytes = (request.targetSizeMb != null && request.targetSizeMb! > 0)
          ? (request.targetSizeMb! * 1024 * 1024).round()
          : null;

      // Referensi 1 (flutter_pdf_compressor/iText): downscale image 816x612 + JPEG quality 10/30/50
      // + remove unused objects/fields + full compression. Tidak bisa full-port di Syncfusion Dart
      // (tanpa akses/mutasi image XObject). Yang di-port: level agresif, flatten form, cleanup metadata.
      // Referensi 2 (ComPDFKit optimize): flags imageQuality/removeBookmarks/removeJavaScript/
      // removeEmbeddedFonts/optimizePageContent/fastWebView + per-image ppi/algorithm. Di-port sebagian:
      // cleanup bookmark/metadata/form/pageContent-via-rebuild; sisanya limitasi API.
      final levels = _compressionLevelsFor(request.level);

      List<int> bestBytes = bytes;
      String? selectedMode;
      var attempts = 0;
      var bookmarksRemoved = false;
      var formsFlattened = false;

      Future<void> tryCompress(
        List<int> source, {
        required PdfCompressionLevel level,
        required bool rebuildPages,
        required String mode,
      }) async {
        attempts++;
        PdfDocument? src;
        PdfDocument? rebuilt;
        try {
          src = PdfDocument(inputBytes: source);
          if (request.removeMetadata) _clearMetadata(src);
          if (request.removeBookmarks) bookmarksRemoved = _clearBookmarks(src) || bookmarksRemoved;
          if (request.flattenForms) formsFlattened = _flattenFormsIfAny(src) || formsFlattened;

          PdfDocument doc = src;
          if (rebuildPages) {
            rebuilt = _rebuildDocument(src);
            if (request.removeMetadata) _clearMetadata(rebuilt);
            // bookmarks/form sudah diterapkan di source; rebuilt tidak membawa bookmark/form.
            rebuilt.compressionLevel = level;
            doc = rebuilt;
          } else {
            src.compressionLevel = level;
          }
          final out = await doc.save();
          if (out.length < bestBytes.length) {
            bestBytes = out;
            selectedMode = mode;
          }
        } finally {
          rebuilt?.dispose();
          src?.dispose();
        }
      }

      for (final level in levels) {
        await tryCompress(bytes, level: level, rebuildPages: false, mode: 'direct-${level.name}');
        if (targetBytes != null && bestBytes.length <= targetBytes) break;

        await tryCompress(bytes, level: level, rebuildPages: true, mode: 'rebuild-${level.name}');
        if (targetBytes != null && bestBytes.length <= targetBytes) break;
      }

      final shouldTryLossy =
          request.mode == CompressMode.lossy ||
          (targetBytes != null && bestBytes.length > targetBytes);
      if (shouldTryLossy) {
        final lossy = await _lossyCompressToTarget(
          bytes,
          targetBytes,
          preferredDpi: request.dpi,
          preferredQuality: request.jpegQuality,
          forceRasterize: request.mode == CompressMode.lossy,
        );
        if (lossy.length < bestBytes.length) {
          bestBytes = lossy;
          selectedMode = request.mode == CompressMode.lossy
              ? 'lossy-rasterize'
              : 'lossy-fallback';
        }
      }

      if (bestBytes.length >= bytes.length) {
        bestBytes = bytes;
        selectedMode = null;
      }

      await _writeBytes(request.outputPath, bestBytes);
      stopwatch.stop();

      final inputMb = bytes.length / (1024 * 1024);
      final outputMb = bestBytes.length / (1024 * 1024);
      final savedBytes = bytes.length - bestBytes.length;
      final savedPct = bytes.isEmpty ? 0.0 : (savedBytes / bytes.length) * 100;
      final warnings = <String>[
        'Kompresi best-effort lokal (Syncfusion). Asli ${inputMb.toStringAsFixed(2)} MB -> hasil ${outputMb.toStringAsFixed(2)} MB (${savedPct.toStringAsFixed(1)}%).',
        if (selectedMode != null)
          'Mode terpilih: $selectedMode (percobaan $attempts, level request: ${request.level.name}).'
        else
          'Tidak ada mode yang menghasilkan ukuran lebih kecil; file asli dipertahankan (PDF mungkin sudah optimal/berbasis vektor/terkompresi).',
        if (request.removeMetadata) 'Metadata dokumen dibersihkan (best-effort).',
        if (request.flattenForms)
          formsFlattened ? 'Form field diratakan (flatten) bila ada.' : 'Flatten form diminta, tetapi tidak ada form/struktur tidak didukung.',
        if (request.removeBookmarks)
          bookmarksRemoved ? 'Bookmark/outline dibersihkan.' : 'Hapus bookmark diminta, tetapi tidak ada bookmark/struktur tidak didukung.',
        'Mode lossy/rasterize (bila aktif/target belum tercapai): render halaman ke gambar lalu encode JPEG (profil DPI/quality) dan rebuild PDF. Ini bisa mengecilkan scan/gambar besar, tetapi menurunkan ketajaman teks/vektor.',
        'Port iText/flutter_pdf_compressor: flatten form + kompresi struktur; downscale/re-encode image XObject per-object tidak tersedia di Syncfusion Dart, jadi lossy memakai rasterisasi halaman penuh sebagai fallback praktis.',
        'Port ComPDFKit optimize (sebagian): setara imageQuality->CompressionLevel, removeBookmarks, flatten form, optimize page content via rebuild+save. Tidak tersedia: per-image PPI/quality/algorithm (jpeg/jbig2/jpeg2000), removeJavaScriptActions, removeEmbeddedFonts, fastWebView, colorSpaceConvert, optimizeToFile. ComPDFKit adalah SDK komersial native (Android/iOS) dengan lisensi.',
      ];

      if (targetBytes != null) {
        if (bestBytes.length <= targetBytes) {
          warnings.add('Target ${request.targetSizeMb!.toStringAsFixed(2)} MB tercapai.');
        } else {
          warnings.add(
            'Target ${request.targetSizeMb!.toStringAsFixed(2)} MB belum tercapai. Batasan: tanpa downsampling/re-encode gambar per-object (butuh iText/Ghostscript/native), target kecil pada PDF bergambar mungkin tidak tercapai.',
          );
        }
      }

      int pageCount = 0;
      PdfDocument? infoDoc;
      try {
        infoDoc = PdfDocument(inputBytes: bestBytes);
        pageCount = infoDoc.pages.count;
      } finally {
        infoDoc?.dispose();
      }

      return PdfOperationResult(
        type: PdfOperationType.compress,
        outputPaths: [request.outputPath],
        inputPageCount: pageCount,
        outputPageCount: pageCount,
        inputBytes: bytes.length,
        outputBytes: bestBytes.length,
        duration: stopwatch.elapsed,
        warnings: warnings,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    }
  }

  @override
  Future<PdfOperationResult> convertToDocx(ConvertToDocxRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    return LibreOfficePdfToWordBackend.convert(request);
  }

  @override
  Future<PdfOperationResult> watermark(WatermarkRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final inputBytes = await File(request.inputPath).readAsBytes();
    PdfDocument? doc;
    try {
      doc = PdfDocument(inputBytes: inputBytes);
      final targetPages = _targetPageNumbers(request.pageRange, doc.pages.count);
      final font = PdfStandardFont(PdfFontFamily.helvetica, request.fontSize);
      for (var i = 0; i < doc.pages.count; i++) {
        if (!targetPages.contains(i + 1)) {
          continue;
        }
        _drawWatermarkOnPage(doc.pages[i], request, font);
      }
      final outBytes = await doc.save();
      await _writeBytes(request.outputPath, outBytes);
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.watermark,
        outputPaths: [request.outputPath],
        outputPageCount: doc.pages.count,
        outputBytes: outBytes.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    } finally {
      doc?.dispose();
    }
  }

  @override
  Future<PdfOperationResult> addPageNumbers(PageNumberRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final inputBytes = await File(request.inputPath).readAsBytes();
    PdfDocument? doc;
    try {
      doc = PdfDocument(inputBytes: inputBytes);
      final total = doc.pages.count;
      final targetPages = _targetPageNumbers(request.pageRange, total);
      var counter = request.startFrom;
      for (var i = 0; i < total; i++) {
        if (!targetPages.contains(i + 1)) {
          continue;
        }
        final label = request.format
            .replaceAll('{n}', counter.toString())
            .replaceAll('{total}', total.toString());
        _drawPageNumberOnPage(doc.pages[i], label, request.position);
        counter++;
      }
      final outBytes = await doc.save();
      await _writeBytes(request.outputPath, outBytes);
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.addPageNumber,
        outputPaths: [request.outputPath],
        outputPageCount: total,
        outputBytes: outBytes.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    } finally {
      doc?.dispose();
    }
  }

  @override
  Future<PdfOperationResult> protect(EncryptRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final inputBytes = await File(request.inputPath).readAsBytes();
    PdfDocument? doc;
    try {
      doc = PdfDocument(inputBytes: inputBytes);
      final security = doc.security;
      security.algorithm = PdfEncryptionAlgorithm.rc4x128Bit;
      if (request.userPassword != null) {
        security.userPassword = request.userPassword!;
      }
      if (request.ownerPassword != null) {
        security.ownerPassword = request.ownerPassword!;
      }
      if (request.permissions.isNotEmpty) {
        final permissions = security.permissions;
        for (final permission in request.permissions) {
          switch (permission) {
            case SecurityPermission.print:
              permissions.add(PdfPermissionsFlags.print);
              break;
            case SecurityPermission.editContent:
              permissions.add(PdfPermissionsFlags.editContent);
              break;
            case SecurityPermission.copyContent:
              permissions.add(PdfPermissionsFlags.copyContent);
              break;
            case SecurityPermission.editAnnotations:
              permissions.add(PdfPermissionsFlags.editAnnotations);
              break;
            case SecurityPermission.accessibilityCopyContent:
              permissions.add(PdfPermissionsFlags.accessibilityCopyContent);
              break;
            case SecurityPermission.fullQualityPrint:
              permissions.add(PdfPermissionsFlags.fullQualityPrint);
              break;
            case SecurityPermission.none:
              break;
          }
        }
      }
      final outBytes = await doc.save();
      await _writeBytes(request.outputPath, outBytes);
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.protect,
        outputPaths: [request.outputPath],
        outputPageCount: doc.pages.count,
        outputBytes: outBytes.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    } finally {
      doc?.dispose();
    }
  }

  @override
  Future<PdfOperationResult> unlock(UnlockRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final inputBytes = await File(request.inputPath).readAsBytes();
    PdfDocument? doc;
    try {
      try {
        doc = PdfDocument(inputBytes: inputBytes, password: request.password);
      } catch (e) {
        throw PdfEncryptedException(
          'Tidak dapat membuka PDF. Periksa password.',
          details: request.inputPath,
          cause: e,
        );
      }
      final outBytes = await doc.save();
      await _writeBytes(request.outputPath, outBytes);
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.unlock,
        outputPaths: [request.outputPath],
        outputPageCount: doc.pages.count,
        outputBytes: outBytes.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    } finally {
      doc?.dispose();
    }
  }

  @override
  Future<PdfOperationResult> imagesToPdf(ImagesToPdfRequest request) async {
    request.validate();
    for (final path in request.imagePaths) {
      _ensureFileExists(path);
    }
    final stopwatch = Stopwatch()..start();
    try {
      final doc = pw.Document();
      for (final path in request.imagePaths) {
        final bytes = Uint8List.fromList(await File(path).readAsBytes());
        final decoded = img.decodeImage(bytes);
        if (decoded == null) {
          throw PdfInvalidInputException('Gagal membaca gambar.', details: path);
        }
        final lower = path.toLowerCase();
        final embedded = (lower.endsWith('.jpg') || lower.endsWith('.jpeg'))
            ? bytes
            : Uint8List.fromList(img.encodePng(decoded));
        final image = pw.MemoryImage(embedded);
        doc.addPage(
          pw.Page(
            pageFormat: _pageFormatForImage(request, decoded),
            build: (context) => pw.Center(
              child: pw.Image(image, fit: _mapImageFit(request.fit)),
            ),
          ),
        );
      }
      final outBytes = Uint8List.fromList(await doc.save());
      await _writeBytes(request.outputPath, outBytes);
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.imagesToPdf,
        outputPaths: [request.outputPath],
        outputPageCount: request.imagePaths.length,
        outputBytes: outBytes.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.imagePaths.first);
    }
  }

  @override
  Future<PdfOperationResult> pdfToImages(PdfToImagesRequest request) async {
    request.validate();
    _ensureFileExists(request.inputPath);
    final stopwatch = Stopwatch()..start();
    final bytes = await File(request.inputPath).readAsBytes();
    try {
      final infoDoc = PdfDocument(inputBytes: bytes);
      final pageCount = infoDoc.pages.count;
      infoDoc.dispose();
      final targetPages = _targetPageNumbers(request.pageRange, pageCount);
      final outDir = Directory(request.outputDir);
      await outDir.create(recursive: true);
      final prefix =
          request.fileNamePrefix ?? _baseNameWithoutExtension(request.inputPath);
      final outputs = <String>[];
      var index = 0;
      await for (final pngBytes in _rasterProvider(bytes, request.dpi.toDouble())) {
        index++;
        if (!targetPages.contains(index)) {
          continue;
        }
        final ext = request.format == PdfImageFormat.png ? 'png' : 'jpg';
        final outPath = p.join(request.outputDir, '${prefix}_$index.$ext');
        final png = Uint8List.fromList(pngBytes);
        if (request.format == PdfImageFormat.png) {
          await File(outPath).writeAsBytes(png, flush: true);
        } else {
          final decoded = img.decodePng(png);
          if (decoded == null) {
            throw PdfEngineException(
              'Gagal mendekode raster PNG.',
              details: outPath,
            );
          }
          final jpeg = img.encodeJpg(decoded, quality: request.jpegQuality);
          await File(outPath).writeAsBytes(jpeg, flush: true);
        }
        outputs.add(outPath);
      }
      if (request.zip) {
        final archive = Archive();
        for (final outPath in outputs) {
          final data = await File(outPath).readAsBytes();
          archive.addFile(ArchiveFile(p.basename(outPath), data.length, data));
        }
        final zipBytes = ZipEncoder().encode(archive);
        final zipPath =
            request.zipPath ?? p.join(request.outputDir, '$prefix.zip');
        await File(zipPath).writeAsBytes(zipBytes, flush: true);
        outputs.add(zipPath);
      }
      stopwatch.stop();
      return PdfOperationResult(
        type: PdfOperationType.pdfToImages,
        outputPaths: outputs,
        inputPageCount: pageCount,
        outputPageCount: outputs.length,
        duration: stopwatch.elapsed,
      );
    } on PdfServiceException {
      rethrow;
    } on Exception catch (e) {
      throw _mapGenericException(e, request.inputPath);
    }
  }

  PdfPageFormat _pageFormatForImage(ImagesToPdfRequest request, img.Image image) {
    switch (request.pageSize) {
      case ImagePageSize.original:
        final scale = 72.0 / request.dpi;
        return PdfPageFormat(image.width * scale, image.height * scale);
      case ImagePageSize.a4:
        return PdfPageFormat.a4;
    }
  }

  pw.BoxFit _mapImageFit(ImageFitMode fit) {
    switch (fit) {
      case ImageFitMode.contain:
        return pw.BoxFit.contain;
      case ImageFitMode.cover:
        return pw.BoxFit.cover;
      case ImageFitMode.fill:
        return pw.BoxFit.fill;
    }
  }

  Set<int> _targetPageNumbers(List<int>? pageRange, int pageCount) {
    if (pageRange == null) {
      return {for (var i = 1; i <= pageCount; i++) i};
    }
    return pageRange.toSet();
  }

  void _drawWatermarkOnPage(PdfPage page, WatermarkRequest request, PdfFont font) {
    final size = page.size;
    final margin = size.width < 200 ? 10.0 : 36.0;
    final int alpha = (request.opacity * 255).round();
    final PdfBrush brush = PdfSolidBrush(PdfColor(0, 0, 0, alpha));
    switch (request.position) {
      case WatermarkPosition.top:
        page.graphics.drawString(
          request.text,
          font,
          brush: brush,
          bounds:
              Rect.fromLTWH(margin, margin, size.width - margin * 2, request.fontSize),
          format: PdfStringFormat(alignment: PdfTextAlignment.left),
        );
        break;
      case WatermarkPosition.bottom:
        page.graphics.drawString(
          request.text,
          font,
          brush: brush,
          bounds: Rect.fromLTWH(
              margin, size.height - margin - request.fontSize, size.width - margin * 2, request.fontSize),
          format: PdfStringFormat(alignment: PdfTextAlignment.left),
        );
        break;
      case WatermarkPosition.center:
        page.graphics.drawString(
          request.text,
          font,
          brush: brush,
          bounds: Rect.fromLTWH(
              margin, (size.height - request.fontSize) / 2, size.width - margin * 2, request.fontSize),
          format: PdfStringFormat(alignment: PdfTextAlignment.center),
        );
        break;
      case WatermarkPosition.diagonal:
        final state = page.graphics.save();
        page.graphics.rotateTransform(-45);
        page.graphics.drawString(
          request.text,
          font,
          brush: brush,
          bounds: Rect.fromLTWH(0, 0, size.width, request.fontSize),
          format: PdfStringFormat(alignment: PdfTextAlignment.center),
        );
        page.graphics.restore(state);
        break;
    }
  }

  void _drawPageNumberOnPage(PdfPage page, String label, PageNumberPosition position) {
    final size = page.size;
    final margin = size.width < 200 ? 10.0 : 36.0;
    final PdfFont font = PdfStandardFont(PdfFontFamily.helvetica, 10.0);
    final PdfBrush brush = PdfSolidBrush(PdfColor(0, 0, 0));
    final bool isLeft = position == PageNumberPosition.headerLeft ||
        position == PageNumberPosition.footerLeft;
    final bool isCenter = position == PageNumberPosition.headerCenter ||
        position == PageNumberPosition.footerCenter;
    final double y;
    switch (position) {
      case PageNumberPosition.headerLeft:
      case PageNumberPosition.headerCenter:
      case PageNumberPosition.headerRight:
        y = margin;
        break;
      default:
        y = size.height - margin - 10.0;
    }
    Rect bounds;
    PdfTextAlignment alignment;
    if (isLeft) {
      bounds = Rect.fromLTWH(margin, y, size.width - margin * 2, 10.0);
      alignment = PdfTextAlignment.left;
    } else if (isCenter) {
      bounds = Rect.fromLTWH(margin, y, size.width - margin * 2, 10.0);
      alignment = PdfTextAlignment.center;
    } else {
      bounds = Rect.fromLTWH(margin, y, size.width - margin, 10.0);
      alignment = PdfTextAlignment.right;
    }
    page.graphics.drawString(
      label,
      font,
      brush: brush,
      bounds: bounds,
      format: PdfStringFormat(alignment: alignment),
    );
  }

  List<PdfCompressionLevel> _compressionLevelsFor(CompressionLevel level) {
    switch (level) {
      case CompressionLevel.high:
        return const [PdfCompressionLevel.best, PdfCompressionLevel.aboveNormal, PdfCompressionLevel.normal];
      case CompressionLevel.medium:
        return const [PdfCompressionLevel.aboveNormal, PdfCompressionLevel.normal];
      case CompressionLevel.low:
        return const [PdfCompressionLevel.normal];
    }
  }

  void _clearMetadata(PdfDocument doc) {
    final info = doc.documentInformation;
    info.title = '';
    info.author = '';
    info.subject = '';
    info.keywords = '';
    info.creator = '';
    info.producer = '';
  }

  bool _flattenFormsIfAny(PdfDocument doc) {
    try {
      final form = doc.form;
      if (form.fields.count > 0) {
        form.flattenAllFields();
        return true;
      }
    } catch (_) {
      // best-effort: some docs have no form or unsupported form structure
    }
    return false;
  }

  bool _clearBookmarks(PdfDocument doc) {
    try {
      final bookmarks = doc.bookmarks;
      if (bookmarks.count > 0) {
        bookmarks.clear();
        return true;
      }
    } catch (_) {}
    return false;
  }

  PdfDocument _rebuildDocument(PdfDocument source) {
    final target = PdfDocument();
    target.pageSettings.margins.all = 0;
    var totalPages = 0;
    for (var i = 0; i < source.pages.count; i++) {
      final sourcePage = source.pages[i];
      final template = sourcePage.createTemplate();
      final size = sourcePage.size;
      final isLandscape = size.width > size.height;
      final section = target.sections!.add();
      section.pageSettings.margins.all = 0;
      section.pageSettings.size = size;
      section.pageSettings.orientation =
          isLandscape ? PdfPageOrientation.landscape : PdfPageOrientation.portrait;
      section.pageSettings.rotate = sourcePage.rotation;
      final newPage = section.pages.add();
      newPage.graphics.drawPdfTemplate(template, Offset.zero, size);
      totalPages++;
    }
    _removeLeadingBlankPageIfPresent(target, expectedMin: totalPages);
    return target;
  }

  List<PdfPageFormat> _pageFormatsFromBytes(List<int> bytes) {
    final doc = PdfDocument(inputBytes: bytes);
    final formats = <PdfPageFormat>[];
    for (var i = 0; i < doc.pages.count; i++) {
      final size = doc.pages[i].size;
      formats.add(PdfPageFormat(size.width, size.height));
    }
    doc.dispose();
    return formats;
  }

  Future<List<int>> _lossyCompressToTarget(
    List<int> bytes,
    int? targetBytes, {
    int? preferredDpi,
    int? preferredQuality,
    bool forceRasterize = false,
  }) async {
    final formats = _pageFormatsFromBytes(bytes);
    final profiles = <(int, int)>[];
    if (preferredDpi != null && preferredQuality != null) {
      profiles.add((preferredDpi, preferredQuality));
    }
    profiles.addAll(const <(int, int)>[
      (150, 80),
      (120, 60),
      (96, 40),
      (72, 20),
    ]);
    final seen = <String>{};
    final unique = <(int, int)>[];
    for (final p in profiles) {
      final key = '${p.$1}-${p.$2}';
      if (seen.add(key)) unique.add(p);
    }

    List<int>? best;
    for (final p in unique) {
      final out = await LossyCompressService.convertToLossyPdf(
        inputBytes: Uint8List.fromList(bytes),
        dpi: p.$1,
        jpegQuality: p.$2,
        pageFormats: formats,
      );
      if (targetBytes != null && out.length <= targetBytes) {
        return out;
      }
      if (best == null || out.length < best.length) {
        best = out;
      }
      if (!forceRasterize && targetBytes == null) break;
    }
    return best ?? bytes;
  }

  PdfPageRotateAngle _mapRotation(
    PdfPageRotateAngle current,
    RotationAngle angle,
  ) {
    final currentDeg = _rotationToDegrees(current);
    final add = switch (angle) {
      RotationAngle.cw90 => 90,
      RotationAngle.cw180 => 180,
      RotationAngle.cw270 => 270,
    };
    return _degreesToRotation((currentDeg + add) % 360);
  }

  int _rotationToDegrees(PdfPageRotateAngle angle) {
    switch (angle) {
      case PdfPageRotateAngle.rotateAngle0:
        return 0;
      case PdfPageRotateAngle.rotateAngle90:
        return 90;
      case PdfPageRotateAngle.rotateAngle180:
        return 180;
      case PdfPageRotateAngle.rotateAngle270:
        return 270;
    }
  }

  PdfPageRotateAngle _degreesToRotation(int degrees) {
    switch (degrees % 360) {
      case 90:
        return PdfPageRotateAngle.rotateAngle90;
      case 180:
        return PdfPageRotateAngle.rotateAngle180;
      case 270:
        return PdfPageRotateAngle.rotateAngle270;
      case 0:
      default:
        return PdfPageRotateAngle.rotateAngle0;
    }
  }

  void _validateOrder(List<int> newOrder, int pageCount) {
    final seen = <int>{};
    for (final p in newOrder) {
      if (p < 1 || p > pageCount) {
        throw PdfInvalidInputException(
          'Nomor halaman reorder di luar jangkauan.',
          details: 'page=$p, pageCount=$pageCount',
        );
      }
      if (!seen.add(p)) {
        throw PdfInvalidInputException(
          'Urutan halaman mengandung duplikat.',
          details: 'page=$p',
        );
      }
    }
  }

  void _removeLeadingBlankPageIfPresent(
    PdfDocument document, {
    required int expectedMin,
  }) {
    if (document.pages.count > expectedMin) {
      try {
        document.pages.removeAt(0);
      } catch (_) {}
    }
  }

  PdfServiceException _mapGenericException(Exception e, String path) {
    if (e.runtimeType.toString() == 'PdfException') {
      final msg = e.toString().toLowerCase();
      if (msg.contains('password') || msg.contains('encrypt')) {
        return PdfEncryptedException(
          'PDF terenkripsi / membutuhkan password.',
          details: path,
          cause: e,
        );
      }
      return PdfEngineException(
        'Gagal memproses PDF.',
        details: e.toString(),
        cause: e,
      );
    }
    return PdfEngineException(
      'Gagal memproses PDF.',
      details: e.toString(),
      cause: e,
    );
  }

  void _ensureFileExists(String path) {
    if (!File(path).existsSync()) {
      throw PdfNotFoundException('File PDF tidak ditemukan.', details: path);
    }
  }

  Future<void> _writeBytes(String path, List<int> bytes) async {
    final out = File(path);
    await out.parent.create(recursive: true);
    await out.writeAsBytes(bytes, flush: true);
  }

  String _baseNameWithoutExtension(String path) {
    return p.basenameWithoutExtension(path);
  }

  String _join(String dir, String name) {
    return p.join(dir, name);
  }
}















