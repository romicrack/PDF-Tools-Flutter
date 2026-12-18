import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart' show PdfPageFormat;

class LossyCompressService {
  static Future<Uint8List> convertToLossyPdf({
    required Uint8List inputBytes,
    required int dpi,
    required int jpegQuality,
    required List<PdfPageFormat> pageFormats,
  }) async {
    final rasters = <PdfRaster>[];
    await for (final r in Printing.raster(inputBytes, dpi: dpi.toDouble())) {
      rasters.add(r);
    }

    final jpegs = <Uint8List>[];
    for (final r in rasters) {
      final png = await r.toPng();
      final image = img.decodePng(Uint8List.fromList(png));
      if (image == null) {
        throw Exception('Gagal mengubah raster ke gambar PNG terbaca.');
      }
      final jpeg = img.encodeJpg(image, quality: jpegQuality);
      jpegs.add(Uint8List.fromList(jpeg));
    }

    final doc = pw.Document();
    final count = pageFormats.length;
    for (var i = 0; i < count && i < jpegs.length; i++) {
      final image = pw.MemoryImage(Uint8List.fromList(jpegs[i]));
      doc.addPage(
        pw.Page(
          pageFormat: pageFormats[i],
          build: (context) => pw.Image(image),
        ),
      );
    }

    return Uint8List.fromList(await doc.save());
  }
}
