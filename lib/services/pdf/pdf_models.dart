enum PdfOperationType { merge, split, rotate, reorder, compress, convertToDocx, watermark, addPageNumber, protect, unlock, imagesToPdf, pdfToImages }

class PdfOperationResult {
  final PdfOperationType type;
  final List<String> outputPaths;
  final int? inputPageCount;
  final int? outputPageCount;
  final int? inputBytes;
  final int? outputBytes;
  final Duration duration;
  final List<String> warnings;

  const PdfOperationResult({
    required this.type,
    required this.outputPaths,
    required this.duration,
    this.inputPageCount,
    this.outputPageCount,
    this.inputBytes,
    this.outputBytes,
    this.warnings = const [],
  });

  String get primaryOutputPath => outputPaths.first;
}

class PdfDocumentInfo {
  final String path;
  final int pageCount;
  final int fileSizeBytes;
  final bool isEncrypted;

  const PdfDocumentInfo({
    required this.path,
    required this.pageCount,
    required this.fileSizeBytes,
    required this.isEncrypted,
  });
}

class MergeRequest {
  final List<String> inputPaths;
  final String outputPath;

  const MergeRequest({required this.inputPaths, required this.outputPath});

  void validate() {
    if (inputPaths.length < 2) {
      throw ArgumentError('Merge membutuhkan minimal 2 file PDF.');
    }
    for (final p in inputPaths) {
      _requirePdfFile(p);
    }
    _requirePdfPath(outputPath, label: 'Output');
  }
}

class SplitRequest {
  final String inputPath;
  final String outputDir;
  final List<PageRange> ranges;
  final String? fileNamePrefix;

  const SplitRequest({
    required this.inputPath,
    required this.outputDir,
    required this.ranges,
    this.fileNamePrefix,
  });

  void validate() {
    _requirePdfFile(inputPath);
    if (ranges.isEmpty) {
      throw ArgumentError('Split membutuhkan minimal 1 rentang halaman.');
    }
    for (final r in ranges) {
      r.validate();
    }
  }
}

class PageRange {
  final int start;
  final int end;

  const PageRange(this.start, this.end);

  void validate() {
    if (start < 1 || end < 1 || end < start) {
      throw ArgumentError('Rentang halaman tidak valid: $start-$end');
    }
  }
}

class RotateRequest {
  final String inputPath;
  final String outputPath;
  final List<PageRotation> rotations;

  const RotateRequest({
    required this.inputPath,
    required this.outputPath,
    required this.rotations,
  });

  void validate() {
    _requirePdfFile(inputPath);
    _requirePdfPath(outputPath, label: 'Output');
    if (rotations.isEmpty) {
      throw ArgumentError('Rotate membutuhkan minimal 1 aturan rotasi.');
    }
  }
}

class PageRotation {
  final int pageNumber;
  final RotationAngle angle;

  const PageRotation({required this.pageNumber, required this.angle});

  void validate() {
    if (pageNumber < 1) {
      throw ArgumentError('Nomor halaman harus >= 1.');
    }
  }
}

enum RotationAngle { cw90, cw180, cw270 }

class ReorderRequest {
  final String inputPath;
  final String outputPath;
  final List<int> newOrder;

  const ReorderRequest({
    required this.inputPath,
    required this.outputPath,
    required this.newOrder,
  });

  void validate() {
    _requirePdfFile(inputPath);
    _requirePdfPath(outputPath, label: 'Output');
    if (newOrder.isEmpty) {
      throw ArgumentError('Urutan halaman baru tidak boleh kosong.');
    }
    if (newOrder.any((p) => p < 1)) {
      throw ArgumentError('Nomor halaman harus >= 1.');
    }
  }
}

enum CompressionLevel { low, medium, high }

enum CompressMode { structural, lossy }

class CompressRequest {
  final String inputPath;
  final String outputPath;
  final CompressionLevel level;
  final bool removeMetadata;
  final double? targetSizeMb; // Target output size in MB; null = default re-save
  final bool removeBookmarks;
  final bool flattenForms;
  final CompressMode mode;
  final int? dpi;
  final int? jpegQuality;

  const CompressRequest({
    required this.inputPath,
    required this.outputPath,
    this.level = CompressionLevel.medium,
    this.removeMetadata = true,
    this.targetSizeMb,
    this.removeBookmarks = false,
    this.flattenForms = true,
    this.mode = CompressMode.structural,
    this.dpi,
    this.jpegQuality,
  });

  void validate() {
    _requirePdfFile(inputPath);
    _requirePdfPath(outputPath, label: 'Output');
    if (targetSizeMb != null && targetSizeMb! <= 0) {
      throw ArgumentError('targetSizeMb harus > 0.');
    }
    if (dpi != null && dpi! <= 0) {
      throw ArgumentError('dpi harus > 0.');
    }
    if (jpegQuality != null && (jpegQuality! < 1 || jpegQuality! > 100)) {
      throw ArgumentError('jpegQuality harus antara 1 dan 100.');
    }
  }
}

class ConvertToDocxRequest {
  final String inputPath;
  final String outputPath;

  const ConvertToDocxRequest({
    required this.inputPath,
    required this.outputPath,
  });

  void validate() {
    _requirePdfFile(inputPath);
    if (!outputPath.toLowerCase().endsWith('.docx')) {
      throw ArgumentError('Output convert harus berekstensi .docx.');
    }
  }
}

enum WatermarkPosition { top, center, bottom, diagonal }

enum PageNumberPosition { headerLeft, headerCenter, headerRight, footerLeft, footerCenter, footerRight }

enum SecurityPermission { none, print, editContent, copyContent, editAnnotations, accessibilityCopyContent, fullQualityPrint }

class WatermarkRequest {
  final String inputPath;
  final String outputPath;
  final String text;
  final WatermarkPosition position;
  final double opacity;
  final double fontSize;
  final List<int>? pageRange;

  const WatermarkRequest({
    required this.inputPath,
    required this.outputPath,
    required this.text,
    required this.position,
    this.opacity = 1.0,
    this.fontSize = 12.0,
    this.pageRange,
  });

  void validate() {
    _requirePdfFile(inputPath);
    _requirePdfPath(outputPath, label: 'Output');
    if (text.trim().isEmpty) {
      throw ArgumentError('Watermark teks tidak boleh kosong.');
    }
    if (opacity < 0 || opacity > 1 || opacity != opacity) {
      throw ArgumentError('Opacity harus antara 0 dan 1.');
    }
    if (fontSize <= 0 || fontSize != fontSize) {
      throw ArgumentError('Font size harus > 0.');
    }
    _requirePageNumbers(pageRange);
  }
}

class PageNumberRequest {
  final String inputPath;
  final String outputPath;
  final String format;
  final PageNumberPosition position;
  final int startFrom;
  final List<int>? pageRange;

  const PageNumberRequest({
    required this.inputPath,
    required this.outputPath,
    required this.format,
    required this.position,
    this.startFrom = 1,
    this.pageRange,
  });

  void validate() {
    _requirePdfFile(inputPath);
    _requirePdfPath(outputPath, label: 'Output');
    if (!format.contains('{n}') || !format.contains('{total}')) {
      throw ArgumentError('Format halaman harus mengandung {n} dan {total}.');
    }
    if (startFrom < 1) {
      throw ArgumentError('startFrom harus >= 1.');
    }
    _requirePageNumbers(pageRange);
  }
}

class EncryptRequest {
  final String inputPath;
  final String outputPath;
  final String? userPassword;
  final String? ownerPassword;
  final List<SecurityPermission> permissions;

  const EncryptRequest({
    required this.inputPath,
    required this.outputPath,
    this.userPassword,
    this.ownerPassword,
    this.permissions = const [],
  });

  void validate() {
    _requirePdfFile(inputPath);
    _requirePdfPath(outputPath, label: 'Output');
    final user = userPassword;
    final owner = ownerPassword;
    if (user == null && owner == null) {
      throw ArgumentError('Encrypt membutuhkan userPassword atau ownerPassword.');
    }
    if (user != null && user.isEmpty) {
      throw ArgumentError('userPassword tidak boleh kosong.');
    }
    if (owner != null && owner.isEmpty) {
      throw ArgumentError('ownerPassword tidak boleh kosong.');
    }
  }
}

class UnlockRequest {
  final String inputPath;
  final String outputPath;
  final String password;

  const UnlockRequest({
    required this.inputPath,
    required this.outputPath,
    required this.password,
  });

  void validate() {
    _requirePdfFile(inputPath);
    _requirePdfPath(outputPath, label: 'Output');
    if (password.isEmpty) {
      throw ArgumentError('Password tidak boleh kosong.');
    }
  }
}

enum ImagePageSize { a4, original }

enum ImageFitMode { contain, cover, fill }

enum PdfImageFormat { png, jpg }

class ImagesToPdfRequest {
  final List<String> imagePaths;
  final String outputPath;
  final ImagePageSize pageSize;
  final ImageFitMode fit;
  final int dpi;

  const ImagesToPdfRequest({
    required this.imagePaths,
    required this.outputPath,
    this.pageSize = ImagePageSize.a4,
    this.fit = ImageFitMode.contain,
    this.dpi = 150,
  });

  void validate() {
    if (imagePaths.isEmpty) {
      throw ArgumentError('ImagesToPdf membutuhkan minimal 1 gambar.');
    }
    for (final path in imagePaths) {
      _requireImageFile(path);
    }
    _requirePdfPath(outputPath, label: 'Output');
    if (dpi <= 0) {
      throw ArgumentError('dpi harus > 0.');
    }
  }
}

class PdfToImagesRequest {
  final String inputPath;
  final String outputDir;
  final List<int>? pageRange;
  final int dpi;
  final PdfImageFormat format;
  final int jpegQuality;
  final bool zip;
  final String? zipPath;
  final String? fileNamePrefix;

  const PdfToImagesRequest({
    required this.inputPath,
    required this.outputDir,
    this.pageRange,
    this.dpi = 150,
    this.format = PdfImageFormat.png,
    this.jpegQuality = 80,
    this.zip = false,
    this.zipPath,
    this.fileNamePrefix,
  });

  void validate() {
    _requirePdfFile(inputPath);
    if (outputDir.trim().isEmpty) {
      throw ArgumentError('Output directory tidak boleh kosong.');
    }
    if (dpi <= 0) {
      throw ArgumentError('dpi harus > 0.');
    }
    if (jpegQuality < 1 || jpegQuality > 100) {
      throw ArgumentError('jpegQuality harus antara 1 dan 100.');
    }
    if (zip && zipPath != null && zipPath!.trim().isEmpty) {
      throw ArgumentError('zipPath tidak boleh kosong.');
    }
    _requirePageNumbers(pageRange);
  }
}

void _requireImageFile(String path) {
  if (path.trim().isEmpty) {
    throw ArgumentError('Path gambar tidak boleh kosong.');
  }
  final lower = path.toLowerCase();
  if (!lower.endsWith('.jpg') &&
      !lower.endsWith('.jpeg') &&
      !lower.endsWith('.png') &&
      !lower.endsWith('.webp')) {
    throw ArgumentError('Format gambar tidak didukung (jpg/png/webp): $path');
  }
}

void _requirePageNumbers(List<int>? pageRange) {
  if (pageRange == null) return;
  for (final p in pageRange) {
    if (p < 1) {
      throw ArgumentError('Nomor halaman harus >= 1.');
    }
  }
}

void _requirePdfFile(String path) {
  _requirePdfPath(path);
}

void _requirePdfPath(String path, {String label = 'Input'}) {
  if (path.trim().isEmpty) {
    throw ArgumentError('$label path tidak boleh kosong.');
  }
  if (!path.toLowerCase().endsWith('.pdf')) {
    throw ArgumentError('$label harus berupa file .pdf: $path');
  }
}
