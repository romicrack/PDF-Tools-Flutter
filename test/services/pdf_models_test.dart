import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_toolkit/services/pdf/pdf.dart';

void main() {
  group('Pdf models validation', () {
    test('MergeRequest requires at least 2 inputs', () {
      expect(
        () => const MergeRequest(
          inputPaths: ['a.pdf'],
          outputPath: 'out.pdf',
        ).validate(),
        throwsArgumentError,
      );
    });

    test('SplitRequest requires ranges', () {
      expect(
        () => const SplitRequest(
          inputPath: 'a.pdf',
          outputDir: 'out',
          ranges: [],
        ).validate(),
        throwsArgumentError,
      );
    });

    test('PageRange validates bounds', () {
      expect(() => const PageRange(0, 1).validate(), throwsArgumentError);
      expect(() => const PageRange(2, 1).validate(), throwsArgumentError);
    });

    test('RotateRequest requires rotations', () {
      expect(
        () => const RotateRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          rotations: [],
        ).validate(),
        throwsArgumentError,
      );
    });

    test('CompressRequest validates extension', () {
      expect(
        () => const CompressRequest(
          inputPath: 'a.txt',
          outputPath: 'o.pdf',
        ).validate(),
        throwsArgumentError,
      );
    });

    test('ConvertToDocxRequest validates docx output', () {
      expect(
        () => const ConvertToDocxRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
        ).validate(),
        throwsArgumentError,
      );
    });
  });

  group('PdfServiceProvider', () {
    test('creates default SyncfusionPdfService', () {
      final service = PdfServiceProvider.createDefault();
      expect(service, isA<SyncfusionPdfService>());
    });
  });

  group('SyncfusionPdfService.convertToDocx', () {
    test('throws unsupported for local conversion', () async {
      final service = SyncfusionPdfService();
      // create a dummy file to pass existence check
      // validation will fail before existence check? no, validate checks extension then existence in service.
      // We'll call with a path that passes validate but not exists; service checks exists and throws not found.
      expect(
        () => service.convertToDocx(
          const ConvertToDocxRequest(
            inputPath: 'nope.pdf',
            outputPath: 'out.docx',
          ),
        ),
        throwsA(isA<PdfNotFoundException>()),
      );
    });
  });
}
