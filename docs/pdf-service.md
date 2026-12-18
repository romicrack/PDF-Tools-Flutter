# PDF Service — keputusan teknis (Engineering2)

## Tujuan
Menyediakan modul layanan PDF lokal untuk: merge, split, rotate/reorder, compress, convert PDF->Word.

## Paket yang dipilih
- `syncfusion_flutter_pdf: ^28.2.7` (engine manipulasi PDF)
  - Alasan: mendukung merge, split/extract, rotate, reorder halaman, enkripsi, dan kompresi dasar pada Windows/Android/iOS/macOS/web via Flutter (pure Dart + platform support). API stabil.
  - Lisensi: Syncfusion Community License (gratis jika memenuhi syarat < $1M revenue dsb) ATAU lisensi komersial. **Perlu konfirmasi legal/eligibility produk sebelum rilis produksi.**
- `pdf: ^3.10.4` (sudah ada) — tidak dipakai untuk manipulasi existing PDF; bisa dipakai nanti untuk generate PDF baru.
- `path`, `path_provider` (sudah ada) — resolusi path output.

## Batasan & realita
- **Merge/Split/Rotate/Reorder**: didukung penuh secara lokal lintas platform (Windows/mobile) oleh Syncfusion.
- **Compress**: Syncfusion mendukung kompresi (compress images, flatten, remove metadata) tapi hasilnya tergantung konten; bukan kompresi "ajaib". Untuk kompresi agresif (rasterize/downsample kuat) butuh engine tambahan/native (Ghostscript) yang **tidak praktis** di mobile. Fallback: kompresi level "standard" via Syncfusion; ekspos level (low/medium/high) yang memetakan ke opsi yang tersedia.
- **Convert PDF -> Word (DOCX)**: **tidak didukung secara lokal cross-platform yang andal.**
  - Opsi lokal: tidak ada paket Dart murni yang fidelity-nya layak.
  - Opsi Windows-only: interop MS Word/LibreOffice (tidak tersedia di mobile).
  - Opsi cloud/API: layanan konversi eksternal (melanggar syarat "lokal" / butuh jaringan & biaya).
  - **Keputusan**: API disiapkan (`convertToDocx`) tapi implementasi default mengembalikan `PdfUnsupportedException` dengan pesan jelas + kode `unsupported`. Arsitektur memakai interface sehingga backend konversi bisa disuntikkan nanti (mis. plugin Windows-native atau service remote opsional) tanpa ubah UI/kontrak.

## Kontrak API (ringkas)
```dart
abstract class PdfService {
  Future<PdfOperationResult> merge(MergeRequest request);
  Future<PdfOperationResult> split(SplitRequest request);
  Future<PdfOperationResult> rotate(RotateRequest request);
  Future<PdfOperationResult> compress(CompressRequest request);
  Future<PdfOperationResult> convertToDocx(ConvertToDocxRequest request);
  Future<PdfOperationResult> watermark(WatermarkRequest request);
  Future<PdfOperationResult> addPageNumbers(PageNumberRequest request);
  Future<PdfOperationResult> protect(EncryptRequest request);
  Future<PdfOperationResult> unlock(UnlockRequest request);
  Future<PdfDocumentInfo> getInfo(String filePath);
}
```
- Semua operasi file-based, lokal, async.
- Output ditulis ke path yang ditentukan (default: folder output yang diberikan caller).
- Error eksplisit via `PdfServiceException` (subtypes: invalidInput, encrypted, notFound, unsupported, engine).

## Struktur
- `lib/services/pdf/pdf_models.dart` — request/response/value objects
- `lib/services/pdf/pdf_service.dart` — interface
- `lib/services/pdf/pdf_service_exception.dart` — error types
- `lib/services/pdf/syncfusion_pdf_service.dart` — implementasi Syncfusion
- `lib/services/pdf/pdf_service_provider.dart` — factory pemilihan backend
