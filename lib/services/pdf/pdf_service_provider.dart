import 'pdf_service.dart';
import 'syncfusion_pdf_service.dart';

class PdfServiceProvider {
  const PdfServiceProvider._();

  static PdfService createDefault() {
    return SyncfusionPdfService();
  }
}
