# PDF Tools (Flutter)

Local-first PDF utility app built with Flutter for Windows and mobile. All processing runs on-device (no backend).

## Features

- **Merge PDF** — Combine multiple PDFs into one file (preserves page size/orientation/rotation).
- **Split PDF** — Split by page ranges or per page; preserves source page orientation/rotation.
- **Compress PDF (best-effort)** — Structural optimization (compression levels, rebuild, metadata cleanup, bookmark removal, form flatten) plus lossy rasterize fallback (render pages via `printing`, JPEG re-encode via `image`, rebuild via `pdf`). DPI/quality profiles: Low (150 DPI / JPEG 80), Medium (120/60), High (96/40), Ultra (72/20), with target-size (KB/MB) loop. Picks the smallest result and shows an amber warning when the target cannot be reached.
- **Rotate / Reorder** — Rotate pages by rule and reorder pages.
- **PDF to Word (Beta, best-effort)** — Uses LibreOffice/`soffice` headless conversion when available; falls back to text extraction -> minimal DOCX with an honest disclaimer.
- **History / Jobs** — Local SQLite (`sqflite` / `sqflite_common_ffi`) job history with open/delete actions.
- **UI** — Responsive Home/Tools/History/Settings, drag-and-drop + file picker, batch compress (multi-file/folder) with per-file summary.

## Tech Stack

- Flutter (Material 3)
- PDF: `syncfusion_flutter_pdf`, `pdf`, `printing`, `image`
- Storage: `sqflite`, `sqflite_common_ffi`, `path_provider`
- Desktop: `window_manager`, `file_picker`, `desktop_drop`

## Run

```bash
flutter pub get
flutter run -d windows   # or android / ios
```

## Notes / Limitations

- Compression is **best-effort**. Syncfusion Flutter cannot mutate image XObjects (no per-object downscale/JPEG re-encode/remove-unused-objects), so exact byte targets are not guaranteed for vector or already-optimized PDFs.
- Lossy mode rasterizes pages (can shrink scanned/image-heavy PDFs, but text/vector sharpness may decrease).
- PDF-to-Word quality depends on the source PDF; install LibreOffice for the best conversion result.
- Optional external backends (Ghostscript/qpdf/LibreOffice) can improve compression/conversion beyond local limits.

## Validation

```bash
flutter analyze lib
flutter test
```
