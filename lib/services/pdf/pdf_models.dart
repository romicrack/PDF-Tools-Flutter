enum PdfOperationType { merge, split, rotate, reorder, compress, convertToDocx }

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
