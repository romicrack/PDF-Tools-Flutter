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

  group('New PDF feature models validation', () {
    test('WatermarkRequest validates text, opacity, font size and page range', () {
      expect(
        () => const WatermarkRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          text: '   ',
          position: WatermarkPosition.center,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const WatermarkRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          text: 'DRAFT',
          position: WatermarkPosition.center,
          opacity: 1.5,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const WatermarkRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          text: 'DRAFT',
          position: WatermarkPosition.center,
          fontSize: 0,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const WatermarkRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          text: 'DRAFT',
          position: WatermarkPosition.center,
          pageRange: [0],
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const WatermarkRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          text: 'DRAFT',
          position: WatermarkPosition.diagonal,
        ).validate(),
        returnsNormally,
      );
    });

    test('PageNumberRequest validates format, startFrom and page range', () {
      expect(
        () => const PageNumberRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          format: 'Halloo',
          position: PageNumberPosition.footerCenter,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const PageNumberRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          format: 'Hal {n} / {total}',
          position: PageNumberPosition.footerCenter,
          startFrom: 0,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const PageNumberRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          format: 'Hal {n} / {total}',
          position: PageNumberPosition.headerRight,
          pageRange: [1, -2],
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const PageNumberRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          format: 'Hal {n} / {total}',
          position: PageNumberPosition.footerLeft,
        ).validate(),
        returnsNormally,
      );
    });

    test('EncryptRequest requires at least one password', () {
      expect(
        () => const EncryptRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const EncryptRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          userPassword: '',
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const EncryptRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          ownerPassword: 'owner',
          permissions: [SecurityPermission.print, SecurityPermission.copyContent],
        ).validate(),
        returnsNormally,
      );
    });

    test('UnlockRequest requires non-empty password', () {
      expect(
        () => const UnlockRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          password: '',
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const UnlockRequest(
          inputPath: 'a.pdf',
          outputPath: 'o.pdf',
          password: 'secret',
        ).validate(),
        returnsNormally,
      );
    });
  });

  group('Image conversion models validation', () {
    test('ImagesToPdfRequest requires images and valid output', () {
      expect(
        () => const ImagesToPdfRequest(
          imagePaths: [],
          outputPath: 'o.pdf',
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const ImagesToPdfRequest(
          imagePaths: ['a.txt'],
          outputPath: 'o.pdf',
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const ImagesToPdfRequest(
          imagePaths: ['a.jpg', 'b.png', 'c.webp'],
          outputPath: 'o.txt',
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const ImagesToPdfRequest(
          imagePaths: ['a.jpg', 'b.png', 'c.webp'],
          outputPath: 'o.pdf',
          dpi: 0,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const ImagesToPdfRequest(
          imagePaths: ['a.jpg', 'b.png', 'c.webp'],
          outputPath: 'o.pdf',
        ).validate(),
        returnsNormally,
      );
    });

    test('PdfToImagesRequest validates path, dpi, quality and range', () {
      expect(
        () => const PdfToImagesRequest(
          inputPath: 'a.pdf',
          outputDir: '',
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const PdfToImagesRequest(
          inputPath: 'a.pdf',
          outputDir: 'out',
          dpi: 0,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const PdfToImagesRequest(
          inputPath: 'a.pdf',
          outputDir: 'out',
          jpegQuality: 0,
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const PdfToImagesRequest(
          inputPath: 'a.pdf',
          outputDir: 'out',
          pageRange: [0],
        ).validate(),
        throwsArgumentError,
      );
      expect(
        () => const PdfToImagesRequest(
          inputPath: 'a.pdf',
          outputDir: 'out',
          format: PdfImageFormat.jpg,
          jpegQuality: 80,
        ).validate(),
        returnsNormally,
      );
    });
  });
}
