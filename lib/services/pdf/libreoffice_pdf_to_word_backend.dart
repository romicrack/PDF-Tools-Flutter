import 'dart:io';

import 'package:path/path.dart' as p;

import 'pdf_models.dart';
import 'pdf_service_exception.dart';

class LibreOfficePdfToWordBackend {
  static Future<String?> detectSofficePath() async {
    const candidates = <String>[
      'soffice',
      'soffice.com',
      'libreoffice',
      r'C:\Program Files\LibreOffice\program\soffice.exe',
      r'C:\Program Files (x86)\LibreOffice\program\soffice.exe',
    ];
    for (final cmd in candidates) {
      try {
        if (cmd.contains(Platform.pathSeparator) || cmd.contains(':')) {
          if (await File(cmd).exists()) return cmd;
          continue;
        }
        final result = await Process.run(
          Platform.isWindows ? 'where' : 'which',
          [cmd],
          runInShell: Platform.isWindows,
        );
        if (result.exitCode == 0) {
          final out = (result.stdout ?? '').toString().trim();
          if (out.isNotEmpty) {
            return out.split(RegExp(r'\r?\n')).first.trim();
          }
        }
      } catch (_) {}
    }
    return null;
  }

  static Future<PdfOperationResult> convert(ConvertToDocxRequest request) async {
    request.validate();
    if (!File(request.inputPath).existsSync()) {
      throw PdfNotFoundException('File PDF tidak ditemukan.', details: request.inputPath);
    }
    final soffice = await detectSofficePath();
    if (soffice == null) {
      throw const PdfUnsupportedException(
        'Konversi PDF ke Word butuh backend eksternal (LibreOffice/soffice) dan tidak ditemukan di sistem ini.',
        details:
            'Install LibreOffice lalu pastikan perintah `soffice` tersedia, atau gunakan mode ekstrak teks (best-effort, tanpa layout/gambar).',
      );
    }

    final stopwatch = Stopwatch()..start();
    final outDir = Directory(p.dirname(request.outputPath));
    await outDir.create(recursive: true);
    final result = await Process.run(
      soffice,
      [
        '--headless',
        '--nologo',
        '--nofirststartwizard',
        '--convert-to',
        'docx',
        '--outdir',
        outDir.path,
        request.inputPath,
      ],
      runInShell: Platform.isWindows,
    );
    if (result.exitCode != 0) {
      throw PdfEngineException(
        'Konversi PDF ke DOCX via LibreOffice gagal.',
        details: '${result.stdout}\n${result.stderr}'.trim(),
      );
    }

    final produced = File(p.join(outDir.path, '${p.basenameWithoutExtension(request.inputPath)}.docx'));
    if (!await produced.exists()) {
      throw const PdfEngineException(
        'LibreOffice selesai tetapi file DOCX output tidak ditemukan.',
      );
    }
    final outFile = File(request.outputPath);
    if (p.normalize(produced.path).toLowerCase() != p.normalize(outFile.path).toLowerCase()) {
      await produced.copy(request.outputPath);
      try {
        await produced.delete();
      } catch (_) {}
    }

    final bytes = await outFile.length();
    stopwatch.stop();
    return PdfOperationResult(
      type: PdfOperationType.convertToDocx,
      outputPaths: [request.outputPath],
      inputBytes: await File(request.inputPath).length(),
      outputBytes: bytes,
      duration: stopwatch.elapsed,
      warnings: const [
        'Konversi dilakukan via backend eksternal LibreOffice (soffice). Hasil layout bisa bervariasi tergantung dokumen.',
      ],
    );
  }
}
