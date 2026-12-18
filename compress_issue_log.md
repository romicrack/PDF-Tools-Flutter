Log konfirmasi: masalah "target compres 1 MB tidak berhasil"

Tanggal: 2026-12-17
Proyek: D:\Projek\flutter\pdf-projek

## Ringkasan
- Input: PDF ~3.03 MB, target: 1.00 MB.
- Hasil: file output tetap ~3.03 MB (tidak ada penurunan signifikan).
- Pesan yang muncul: "Target 1.00 MB belum tercapai ... Engine lokal ini best-effort ...".
- Ini bukan crash/error kode; ini peringatan best-effort dari alur kompresi lokal.

## Penyebab
1. Engine lokal (Syncfusion Flutter PDF) hanya melakukan optimasi struktur/re-save dan setel `PdfCompressionLevel`
   (best/aboveNormal/normal). API yang tersedia tidak mengekspos kontrol kualitas gambar (imageQuality/downsample).
2. PDF 3.03 MB kemungkinan sudah optimal atau berbasis vektor/gambar terkompres, sehingga re-save dengan
   level berbeda tidak mengecil lebih jauh.
3. Target presisi (3.03 MB -> 1.00 MB) memerlukan downsampling/rasterisasi halaman atau tool eksternal
   (mis. Ghostscript / qpdf) yang belum tersedia di lingkungan ini.

## Perubahan yang sudah dilakukan (fix sebelumnya)
- `SyncfusionPdfService.compress` kini mencoba beberapa level, membersihkan metadata bila diminta,
  memilih output terkecil, dan berhenti awal bila hasil <= target.
- UI Compress: target belum tercapai ditampilkan sebagai *warning* (ambar), bukan error merah; file output
  tetap dibuat dan tombol "Buka file" tersedia.
- `flutter analyze lib` => No issues found.
- `flutter test` => 9 passed.

## Kesimpulan
- Kompresi tetap best-effort; mencapai target kecil secara pasti butuh backend/native tambahan.
- Jika pengguna membutuhkan target presisi, cadangkan install Ghostscript (gswin64c) atau gunakan tool CLI
  eksternal sebelum/terpisah dari aplikasi Flutter.
