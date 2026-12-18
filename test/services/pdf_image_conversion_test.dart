import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:pdf_toolkit/services/pdf/pdf.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sfpdf;

Future<File> _writeImage(String path, {required int width, required int height, bool jpeg = false}) async {
  final image = img.Image(width: width, height: height);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      image.setPixelRgba(x, y, (x * 6) % 256, (y * 8) % 256, 120, 255);
    }
  }
  final bytes = jpeg ? img.encodeJpg(image) : img.encodePng(image);
  final file = File(path);
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

Future<File> _createSamplePdf(String path, {int pages = 2}) async {
  final doc = sfpdf.PdfDocument();
  for (var i = 0; i < pages; i++) {
    doc.pages.add().graphics.drawString(
          'Halaman ${i + 1}',
          sfpdf.PdfStandardFont(sfpdf.PdfFontFamily.helvetica, 12),
        );
  }
  final bytes = await doc.save();
  doc.dispose();
  final file = File(path);
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('pdf_image_conv_');
  });

  tearDown(() async {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('imagesToPdf builds a PDF from png and jpg in order', () async {
    final png = await _writeImage(p.join(dir.path, 'a.png'), width: 60, height: 40);
    final jpg = await _writeImage(p.join(dir.path, 'b.jpg'), width: 80, height: 50, jpeg: true);
    final out = p.join(dir.path, 'out.pdf');
    final service = SyncfusionPdfService();

    final result = await service.imagesToPdf(
      ImagesToPdfRequest(
        imagePaths: [png.path, jpg.path],
        outputPath: out,
        pageSize: ImagePageSize.a4,
        fit: ImageFitMode.contain,
      ),
    );

    expect(File(out).existsSync(), isTrue);
    expect(result.type, PdfOperationType.imagesToPdf);
    expect(result.outputPageCount, 2);
    final doc = sfpdf.PdfDocument(inputBytes: await File(out).readAsBytes());
    expect(doc.pages.count, 2);
    doc.dispose();
  });

  test('imagesToPdf supports original page size', () async {
    final png = await _writeImage(p.join(dir.path, 'orig.png'), width: 120, height: 90);
    final out = p.join(dir.path, 'orig.pdf');
    final result = await SyncfusionPdfService().imagesToPdf(
      ImagesToPdfRequest(
        imagePaths: [png.path],
        outputPath: out,
        pageSize: ImagePageSize.original,
        dpi: 150,
      ),
    );
    expect(File(out).existsSync(), isTrue);
    expect(result.outputPageCount, 1);
  });

  test('pdfToImages renders pages to png and honors pageRange', () async {
    final pdf = await _createSamplePdf(p.join(dir.path, 'in.pdf'), pages: 3);
    final outDir = p.join(dir.path, 'images');
    final fakeRaster = (Uint8List bytes, double dpi) async* {
      for (var i = 0; i < 3; i++) {
        final image = img.Image(width: 20, height: 10);
        img.fill(image, color: img.ColorRgb8(10 * i, 20, 30));
        yield Uint8List.fromList(img.encodePng(image));
      }
    };
    final result = await SyncfusionPdfService(rasterProvider: fakeRaster).pdfToImages(
      PdfToImagesRequest(
        inputPath: pdf.path,
        outputDir: outDir,
        pageRange: const [2],
        dpi: 72,
        format: PdfImageFormat.png,
      ),
    );

    expect(Directory(outDir).existsSync(), isTrue);
    expect(result.type, PdfOperationType.pdfToImages);
    expect(result.outputPaths.length, 1);
    expect(File(result.outputPaths.first).existsSync(), isTrue);
    expect(p.extension(result.outputPaths.first), '.png');
  });

  test('pdfToImages renders jpg and writes optional zip', () async {
    final pdf = await _createSamplePdf(p.join(dir.path, 'in2.pdf'), pages: 2);
    final outDir = p.join(dir.path, 'images2');
    final fakeRaster = (Uint8List bytes, double dpi) async* {
      for (var i = 0; i < 2; i++) {
        final image = img.Image(width: 20, height: 10);
        img.fill(image, color: img.ColorRgb8(50, 60, 70 + i));
        yield Uint8List.fromList(img.encodePng(image));
      }
    };
    final result = await SyncfusionPdfService(rasterProvider: fakeRaster).pdfToImages(
      PdfToImagesRequest(
        inputPath: pdf.path,
        outputDir: outDir,
        dpi: 72,
        format: PdfImageFormat.jpg,
        jpegQuality: 70,
        zip: true,
      ),
    );

    expect(result.outputPaths.length, 3);
    expect(result.outputPaths.where((path) => p.extension(path) == '.jpg').length, 2);
    final zipPath = result.outputPaths.firstWhere((path) => p.extension(path) == '.zip');
    expect(File(zipPath).existsSync(), isTrue);
    expect(File(zipPath).lengthSync(), greaterThan(0));
  });
}
