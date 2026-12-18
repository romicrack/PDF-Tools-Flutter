import 'pdf_models.dart';

abstract class PdfService {
  Future<PdfDocumentInfo> getInfo(String filePath);
  Future<PdfOperationResult> merge(MergeRequest request);
  Future<PdfOperationResult> split(SplitRequest request);
  Future<PdfOperationResult> rotate(RotateRequest request);
  Future<PdfOperationResult> reorder(ReorderRequest request);
  Future<PdfOperationResult> compress(CompressRequest request);
  Future<PdfOperationResult> convertToDocx(ConvertToDocxRequest request);
}