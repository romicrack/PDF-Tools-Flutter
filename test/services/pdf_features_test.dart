import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pdf_toolkit/services/pdf/pdf.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart' as sfpdf;

Future<File> _createSamplePdf(String path, {int pages = 2}) async {
  final doc = sfpdf.PdfDocument();
  for (var i = 0; i < pages; i++) {
    doc.pages
        .add()
        .graphics
        .drawString('Halaman ${i + 1}', sfpdf.PdfStandardFont(sfpdf.PdfFontFamily.helvetica, 12));
  }
  final bytes = await doc.save();
  doc.dispose();
  final file = File(path);
  await file.writeAsBytes(bytes, flush: true);
  return file;
}

void main() {
  late Directory dir;
  late String input;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('pdf_features_');
    input = p.join(dir.path, 'in.pdf');
    await _createSamplePdf(input);
  });

  tearDown(() async {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('watermark writes output PDF for all positions', () async {
    final service = SyncfusionPdfService();
    for (final position in WatermarkPosition.values) {
      final out = p.join(dir.path, 'wm_${position.name}.pdf');
      final result = await service.watermark(
        WatermarkRequest(
          inputPath: input,
          outputPath: out,
          text: 'DRAFT',
          position: position,
          opacity: 0.5,
          fontSize: 24,
        ),
      );
      expect(File(out).existsSync(), isTrue, reason: 'position=$position');
      expect(result.type, PdfOperationType.watermark);
      expect(result.outputPageCount, 2);
    }
  });

  test('addPageNumbers writes output PDF for all positions', () async {
    final service = SyncfusionPdfService();
    for (final position in PageNumberPosition.values) {
      final out = p.join(dir.path, 'pn_${position.name}.pdf');
      final result = await service.addPageNumbers(
        PageNumberRequest(
          inputPath: input,
          outputPath: out,
          format: 'Hal {n} / {total}',
          position: position,
          startFrom: 1,
        ),
      );
      expect(File(out).existsSync(), isTrue, reason: 'position=$position');
      expect(result.type, PdfOperationType.addPageNumber);
    }
  });

  test('protect and unlock round trip', () async {
    final service = SyncfusionPdfService();
    final protected = p.join(dir.path, 'protected.pdf');
    final unlocked = p.join(dir.path, 'unlocked.pdf');

    final protectResult = await service.protect(
      EncryptRequest(
        inputPath: input,
        outputPath: protected,
        userPassword: 'secret',
        ownerPassword: 'owner',
        permissions: const [SecurityPermission.print],
      ),
    );
    expect(File(protected).existsSync(), isTrue);
    expect(protectResult.type, PdfOperationType.protect);

    final unlockResult = await service.unlock(
      UnlockRequest(
        inputPath: protected,
        outputPath: unlocked,
        password: 'secret',
      ),
    );
    expect(File(unlocked).existsSync(), isTrue);
    expect(unlockResult.type, PdfOperationType.unlock);
  });

  test('unlock with wrong password throws PdfEncryptedException', () async {
    final service = SyncfusionPdfService();
    final protected = p.join(dir.path, 'protected2.pdf');
    await service.protect(
      EncryptRequest(
        inputPath: input,
        outputPath: protected,
        userPassword: 'secret',
      ),
    );
    expect(
      () => service.unlock(
        UnlockRequest(
          inputPath: protected,
          outputPath: p.join(dir.path, 'bad.pdf'),
          password: 'wrong',
        ),
      ),
      throwsA(isA<PdfEncryptedException>()),
    );
  });
}
