import 'dart:io';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';

import '../../../data/models/job.dart';
import '../../../data/repositories/job_repository.dart';
import '../../../services/pdf/pdf.dart';
import '../../../services/pdf/libreoffice_pdf_to_word_backend.dart';
import '../../../services/pdf_to_word_fallback.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isCompact = width < 700;
    final pages = [
      HomeTab(onGoTools: () => setState(() => _index = 1)),
      const ToolsTab(),
      const HistoryTab(),
      const SettingsTab(),
    ];
    return Scaffold(
      body: Row(
        children: [
          if (!isCompact)
            NavigationRail(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              extended: width > 1100,
              labelType: width > 1100
                  ? NavigationRailLabelType.none
                  : (width > 900
                        ? NavigationRailLabelType.all
                        : NavigationRailLabelType.selected),
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Image.asset('assets/images/app_logo.png', width: 36, height: 36),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: Text('Home'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.build_outlined),
                  selectedIcon: Icon(Icons.build),
                  label: Text('Tools'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history),
                  label: Text('History'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: Text('Settings'),
                ),
              ],
            ),
          if (!isCompact) const VerticalDivider(width: 1),
          Expanded(child: SafeArea(child: pages[_index])),
        ],
      ),
      bottomNavigationBar: isCompact
          ? NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.build_outlined),
                  selectedIcon: Icon(Icons.build),
                  label: 'Tools',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history),
                  label: 'History',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            )
          : null,
    );
  }
}

class HomeTab extends StatelessWidget {
  final VoidCallback onGoTools;
  const HomeTab({super.key, required this.onGoTools});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset('assets/images/app_logo.png', width: 40, height: 40),
              const SizedBox(width: 12),
              Text(
                'PDF Toolkit',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Olah PDF lokal di Windows & mobile. Cepat, privat, tanpa backend.',
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: Colors.grey[700]),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth > 900;
                final cards = [
                  _HomeCard(
                    icon: Icons.merge_type,
                    color: Colors.blue,
                    title: 'Merge PDF',
                    subtitle: 'Gabungkan banyak PDF jadi satu file.',
                    onTap: onGoTools,
                  ),
                  _HomeCard(
                    icon: Icons.call_split,
                    color: Colors.orange,
                    title: 'Split PDF',
                    subtitle: 'Pisahkan per rentang / tiap halaman.',
                    onTap: onGoTools,
                  ),
                  _HomeCard(
                    icon: Icons.delete_sweep,
                    color: Colors.red,
                    title: 'Hapus/Ekstrak Halaman',
                    subtitle: 'Hapus atau ekstrak halaman pilihan ke PDF baru.',
                    onTap: onGoTools,
                  ),
                  _HomeCard(
                    icon: Icons.description,
                    color: Colors.green,
                    title: 'PDF ke Word (Beta)',
                    subtitle:
                        'Konversi best-effort, hasil bisa perlu dirapikan.',
                    onTap: onGoTools,
                  ),
                  _HomeCard(
                    icon: Icons.history,
                    color: Colors.purple,
                    title: 'Riwayat',
                    subtitle: 'Lihat job, buka hasil, atau hapus.',
                    onTap: onGoTools,
                  ),
                ];
                if (wide) {
                  return Row(
                    children: cards
                        .map(
                          (e) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: e,
                            ),
                          ),
                        )
                        .toList(),
                  );
                }
                return GridView.count(
                  crossAxisCount: c.maxWidth > 500 ? 2 : 1,
                  childAspectRatio: 1.6,
                  children: cards
                      .map(
                        (e) =>
                            Padding(padding: const EdgeInsets.all(8), child: e),
                      )
                      .toList(),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: const [
              _Badge(icon: Icons.lock_outline, label: 'Lokal / offline'),
              _Badge(icon: Icons.desktop_windows, label: 'Windows + Mobile'),
              _Badge(icon: Icons.touch_app_outlined, label: 'Drag & drop'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final IconData icon;
  final String label;
  const _Badge({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 16),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _HomeCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _HomeCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color),
              ),
              const Spacer(),
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[700]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ToolsTab extends StatefulWidget {
  const ToolsTab({super.key});
  @override
  State<ToolsTab> createState() => _ToolsTabState();
}

class _ToolsTabState extends State<ToolsTab>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 9, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Text(
            'Tools',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
        ),
        TabBar(
          controller: _tab,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(icon: Icon(Icons.merge_type), text: 'Merge PDF'),
            Tab(icon: Icon(Icons.call_split), text: 'Split PDF'),
            Tab(icon: Icon(Icons.compress), text: 'Compress PDF'),
            Tab(icon: Icon(Icons.rotate_right), text: 'Rotate PDF'),
            Tab(icon: Icon(Icons.reorder), text: 'Reorder Pages'),
            Tab(icon: Icon(Icons.delete_sweep), text: 'Hapus/Ekstrak Halaman'),
            Tab(icon: Icon(Icons.description), text: 'PDF ke Word (Beta)'),
          ],
        ),
        const Divider(height: 1),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: const [
              MergeTool(),
              SplitTool(),
              CompressTool(),
              RotateTool(),
              ReorderTool(),
              PagesEditTool(),
              PdfToWordTool(),
            ],
          ),
        ),
      ],
    );
  }
}

class FileItem {
  final String path;
  final int bytes;
  FileItem(this.path, this.bytes);
  String get name => p.basename(path);
}

Future<List<FileItem>> pickPdfFiles() async {
  final result = await FilePicker.platform.pickFiles(
    allowMultiple: true,
    type: FileType.custom,
    allowedExtensions: ['pdf'],
  );
  if (result == null) return [];
  return result.paths.whereType<String>().map((path) {
    final f = File(path);
    return FileItem(path, f.existsSync() ? f.lengthSync() : 0);
  }).toList();
}

String fmtBytes(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

Future<String> defaultOutputDir() async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory(p.join(docs.path, 'PDFToolkit', 'output'));
  if (!dir.existsSync()) dir.createSync(recursive: true);
  return dir.path;
}

class MergeTool extends StatefulWidget {
  const MergeTool({super.key});
  @override
  State<MergeTool> createState() => _MergeToolState();
}

class _MergeToolState extends State<MergeTool> {
  final List<FileItem> _files = [];
  bool _dragging = false;
  bool _running = false;
  double _progress = 0;
  String? _message;
  bool _error = false;
  

  Future<void> _pick() async {
    final picked = await pickPdfFiles();
    if (picked.isNotEmpty) setState(() => _files.addAll(picked));
  }

  void _onDrop(DropDoneDetails d) {
    final paths = d.files
        .map((f) => f.path)
        .where((p) => p.toLowerCase().endsWith('.pdf'));
    setState(() {
      _dragging = false;
      for (final path in paths) {
        final f = File(path);
        _files.add(FileItem(path, f.existsSync() ? f.lengthSync() : 0));
      }
    });
  }

  Future<void> _run() async {
    if (_files.length < 2) {
      setState(() {
        _message = 'Pilih minimal 2 file PDF untuk digabung.';
        _error = true;
      });
      return;
    }
    setState(() {
      _running = true;
      _progress = 0.1;
      _message = null;
      _error = false;
    });
    final repo = context.read<JobRepository>();
    final outDir = await defaultOutputDir();
    final outPath = p.join(
      outDir,
      'merged_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    final job = JobRecord(
      type: 'merge',
      status: 'running',
      inputPaths: _files.map((e) => e.path).toList(),
      options: const {'mode': 'merge'},
      createdAt: DateTime.now(),
      startedAt: DateTime.now(),
      progress: 0.1,
    );
    final id = await repo.insertJob(job);
    try {
      final service = PdfServiceProvider.createDefault();
      final result = await service.merge(
        MergeRequest(
          inputPaths: _files.map((e) => e.path).toList(),
          outputPath: outPath,
        ),
      );
      setState(() => _progress = 1);
      await repo.updateJob(
        job.copyWith(
          id: id,
          status: 'done',
          outputPaths: result.outputPaths,
          progress: 1,
          finishedAt: DateTime.now(),
        ),
      );
      setState(() {
        _message = 'Berhasil: ${result.primaryOutputPath}';
        _error = false;
      });
    } catch (e) {
      await repo.updateJob(
        job.copyWith(
          id: id,
          status: 'failed',
          errorMessage: '$e',
          progress: 0,
          finishedAt: DateTime.now(),
        ),
      );
      setState(() {
        _message = 'Gagal: $e';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Gabungkan beberapa PDF menjadi satu file. Urutkan dengan drag handle.',
          ),
          const SizedBox(height: 12),
          DropTarget(
            onDragEntered: (_) => setState(() => _dragging = true),
            onDragExited: (_) => setState(() => _dragging = false),
            onDragDone: _onDrop,
            child: Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _dragging
                    ? Colors.blue.withValues(alpha: 0.08)
                    : Colors.grey.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _dragging ? Colors.blue : Colors.grey.shade300,
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.cloud_upload_outlined,
                      size: 36,
                      color: _dragging ? Colors.blue : Colors.grey,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Drag & drop PDF di sini (Windows) atau pakai tombol Pilih File',
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(
                onPressed: _running ? null : _pick,
                icon: const Icon(Icons.add),
                label: const Text('Pilih File PDF'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _files.isEmpty || _running
                    ? null
                    : () => setState(_files.clear),
                icon: const Icon(Icons.clear),
                label: const Text('Bersihkan'),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: _running || _files.length < 2 ? null : _run,
                icon: const Icon(Icons.merge_type),
                label: const Text('Gabungkan'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_running)
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    _error ? Icons.error_outline : Icons.check_circle_outline,
                    color: _error ? Colors.red : Colors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _error ? Colors.red : Colors.green[800],
                      ),
                    ),
                  ),
                  if (!_error && _message!.contains(':'))
                    TextButton(
                      onPressed: () =>
                          OpenFilex.open(_message!.split(': ').last),
                      child: const Text('Buka file'),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: _files.isEmpty
                ? const Center(child: Text('Belum ada file dipilih.'))
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    itemCount: _files.length,
                    onReorder: (oldIndex, newIndex) {
                      setState(() {
                        if (newIndex > oldIndex) newIndex -= 1;
                        final item = _files.removeAt(oldIndex);
                        _files.insert(newIndex, item);
                      });
                    },
                    itemBuilder: (context, index) {
                      final f = _files[index];
                      return ListTile(
                        key: ValueKey(f.path + index.toString()),
                        leading: ReorderableDragStartListener(
                          index: index,
                          child: const Icon(Icons.drag_handle),
                        ),
                        title: Text(
                          f.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          f.path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(fmtBytes(f.bytes)),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: _running
                                  ? null
                                  : () =>
                                        setState(() => _files.removeAt(index)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class SplitTool extends StatefulWidget {
  const SplitTool({super.key});
  @override
  State<SplitTool> createState() => _SplitToolState();
}

class _SplitToolState extends State<SplitTool> {
  FileItem? _file;
  bool _dragging = false;
  bool _running = false;
  String _mode = 'range'; // range | each
  final _rangeCtrl = TextEditingController(text: '1-1');
  String? _message;
  bool _error = false;
  

  @override
  void dispose() {
    _rangeCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await pickPdfFiles();
    if (picked.isNotEmpty) setState(() => _file = picked.first);
  }

  void _onDrop(DropDoneDetails d) {
    final path = d.files
        .map((f) => f.path)
        .firstWhere((p) => p.toLowerCase().endsWith('.pdf'), orElse: () => '');
    if (path.isEmpty) return;
    final f = File(path);
    setState(() {
      _dragging = false;
      _file = FileItem(path, f.existsSync() ? f.lengthSync() : 0);
    });
  }

  List<PageRange> _parseRanges(String input, int maxPage) {
    final ranges = <PageRange>[];
    for (final part in input.split(',')) {
      final t = part.trim();
      if (t.isEmpty) continue;
      if (t.contains('-')) {
        final bits = t.split('-');
        final start = int.parse(bits[0].trim());
        final end = int.parse(bits[1].trim());
        ranges.add(PageRange(start, end > maxPage ? maxPage : end));
      } else {
        final p = int.parse(t);
        ranges.add(PageRange(p, p));
      }
    }
    return ranges;
  }

  Future<void> _run() async {
    if (_file == null) {
      setState(() {
        _message = 'Pilih satu file PDF.';
        _error = true;
      });
      return;
    }
    setState(() {
      _running = true;
      _message = null;
      _error = false;
    });
    final repo = context.read<JobRepository>();
    final outDir = p.join(
      await defaultOutputDir(),
      'split_${DateTime.now().millisecondsSinceEpoch}',
    );
    final service = PdfServiceProvider.createDefault();
    final job = JobRecord(
      type: 'split',
      status: 'running',
      inputPaths: [_file!.path],
      options: {'mode': _mode, 'range': _rangeCtrl.text},
      createdAt: DateTime.now(),
      startedAt: DateTime.now(),
      progress: 0.1,
    );
    final id = await repo.insertJob(job);
    try {
      final info = await service.getInfo(_file!.path);
      final ranges = _mode == 'each'
          ? List<PageRange>.generate(
              info.pageCount,
              (i) => PageRange(i + 1, i + 1),
            )
          : _parseRanges(_rangeCtrl.text, info.pageCount);
      if (ranges.isEmpty) throw Exception('Rentang halaman tidak valid.');
      final result = await service.split(
        SplitRequest(
          inputPath: _file!.path,
          outputDir: outDir,
          ranges: ranges,
          fileNamePrefix: p.basenameWithoutExtension(_file!.path),
        ),
      );
      await repo.updateJob(
        job.copyWith(
          id: id,
          status: 'done',
          outputPaths: result.outputPaths,
          progress: 1,
          finishedAt: DateTime.now(),
        ),
      );
      setState(() {
        _message = 'Berhasil: ${result.outputPaths.length} file di $outDir';
        _error = false;
      });
    } catch (e) {
      await repo.updateJob(
        job.copyWith(
          id: id,
          status: 'failed',
          errorMessage: '$e',
          progress: 0,
          finishedAt: DateTime.now(),
        ),
      );
      setState(() {
        _message = 'Gagal: $e';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Pisahkan PDF per rentang halaman atau tiap halaman.'),
          const SizedBox(height: 12),
          DropTarget(
            onDragEntered: (_) => setState(() => _dragging = true),
            onDragExited: (_) => setState(() => _dragging = false),
            onDragDone: _onDrop,
            child: Container(
              height: 100,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _dragging
                    ? Colors.orange.withValues(alpha: 0.08)
                    : Colors.grey.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _dragging ? Colors.orange : Colors.grey.shade300,
                ),
              ),
              child: Center(
                child: Text(
                  _file == null
                      ? 'Drag & drop 1 PDF di sini atau klik Pilih File'
                      : 'Dipilih: ${_file!.name} (${fmtBytes(_file!.bytes)})',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _running ? null : _pick,
                icon: const Icon(Icons.upload_file),
                label: const Text('Pilih File PDF'),
              ),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'range', label: Text('Rentang')),
                  ButtonSegment(value: 'each', label: Text('Tiap halaman')),
                ],
                selected: {_mode},
                onSelectionChanged: _running
                    ? null
                    : (s) => setState(() => _mode = s.first),
              ),
              if (_mode == 'range')
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: _rangeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Rentang (mis. 1-3,5)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              FilledButton.icon(
                onPressed: _running ? null : _run,
                icon: const Icon(Icons.call_split),
                label: const Text('Split'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_running) const LinearProgressIndicator(),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    _error ? Icons.error_outline : Icons.check_circle_outline,
                    color: _error ? Colors.red : Colors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _error ? Colors.red : Colors.green[800],
                      ),
                    ),
                  ),
                  if (!_error)
                    TextButton(
                      onPressed: () async {
                        final dir = _message!.split(' di ').last;
                        await OpenFilex.open(dir);
                      },
                      child: const Text('Buka folder'),
                    ),
                ],
              ),
            ),
          const Spacer(),
          const Text(
            'Contoh rentang: 1-3,5,8-10. Mode "Tiap halaman" membuat 1 file per halaman.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

enum CompressStatus { idle, running, success, warning, error }

class CompressTool extends StatefulWidget {
  const CompressTool({super.key});
  @override
  State<CompressTool> createState() => _CompressToolState();
}

class _FileResult {
  final String name;
  final double inMb;
  final double? outMb;
  final bool targetReached;
  final String? error;
  final String? output;
  final List<String> warnings;
  const _FileResult({
    required this.name,
    required this.inMb,
    this.outMb,
    this.targetReached = true,
    this.error,
    this.output,
    this.warnings = const [],
  });
}

class _CompressToolState extends State<CompressTool> {
  List<FileItem> _files = [];
  bool _dragging = false;
  bool _running = false;
  String _mode = 'structural'; // structural | lossy
  String _preset = 'medium'; // low, medium, high, ultra
  final _targetCtrl = TextEditingController(text: '2.0');
  String _unit = 'MB';
  bool _removeBookmarks = false;
  bool _flattenForms = true;
  String? _message;
  CompressStatus _status = CompressStatus.idle;
  List<_FileResult> _results = [];
  double _progress = 0;

  static const Map<String, (int, int)> _lossyProfiles = {
    'low': (150, 80),
    'medium': (120, 60),
    'high': (96, 40),
    'ultra': (72, 20),
  };

  @override
  void dispose() {
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await pickPdfFiles();
    if (picked.isNotEmpty) setState(() => _files.addAll(picked));
  }

  Future<void> _pickFolder() async {
    final dir = await FilePicker.platform.getDirectoryPath();
    if (dir == null) return;
    final files = <FileItem>[];
    for (final entity in Directory(dir).listSync(recursive: true)) {
      if (entity is File && entity.path.toLowerCase().endsWith('.pdf')) {
        files.add(FileItem(entity.path, entity.lengthSync()));
      }
    }
    if (files.isNotEmpty) setState(() => _files.addAll(files));
  }

  void _onDrop(DropDoneDetails d) {
    final pdfs = d.files
        .map((f) => f.path)
        .where((p) => p.toLowerCase().endsWith('.pdf'))
        .toList();
    if (pdfs.isEmpty) return;
    setState(() {
      _dragging = false;
      for (final path in pdfs) {
        final f = File(path);
        _files.add(FileItem(path, f.existsSync() ? f.lengthSync() : 0));
      }
    });
  }

  CompressionLevel get _level => switch (_preset) {
        'low' => CompressionLevel.low,
        'high' || 'ultra' => CompressionLevel.high,
        _ => CompressionLevel.medium,
      };

  double? get _targetMb {
    if (_targetCtrl.text.isEmpty) return null;
    final v = double.tryParse(_targetCtrl.text);
    if (v == null || v <= 0) return null;
    return _unit == 'KB' ? v / 1024 : v;
  }

  (int?, int?) get _lossyProfile => _lossyProfiles[_preset] ?? _lossyProfiles['medium']!;

  Future<void> _run() async {
    if (_files.isEmpty) {
      setState(() {
        _message = 'Pilih satu atau beberapa file PDF.';
        _status = CompressStatus.error;
      });
      return;
    }
    setState(() {
      _running = true;
      _message = null;
      _results = [];
      _status = CompressStatus.running;
      _progress = 0;
    });
    final repo = context.read<JobRepository>();
    final outDir = await defaultOutputDir();
    final targetMb = _targetMb;
    final (dpi, jpegQuality) = _lossyProfile;
    var done = 0;
    for (final file in _files) {
      final outPath = p.join(
        outDir,
        '${p.basenameWithoutExtension(file.name)}_compressed_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      final job = JobRecord(
        type: 'compress',
        status: 'running',
        inputPaths: [file.path],
        options: {
          'mode': _mode,
          'preset': _preset,
          'targetMb': targetMb,
          'dpi': _mode == 'lossy' ? dpi : null,
          'jpegQuality': _mode == 'lossy' ? jpegQuality : null,
        },
        createdAt: DateTime.now(),
        startedAt: DateTime.now(),
        progress: 0.1,
      );
      final id = await repo.insertJob(job);
      try {
        final service = PdfServiceProvider.createDefault();
        final result = await service.compress(
          CompressRequest(
            inputPath: file.path,
            outputPath: outPath,
            mode: _mode == 'lossy' ? CompressMode.lossy : CompressMode.structural,
            level: _level,
            targetSizeMb: targetMb,
            dpi: _mode == 'lossy' ? dpi : null,
            jpegQuality: _mode == 'lossy' ? jpegQuality : null,
            removeMetadata: true,
            removeBookmarks: _removeBookmarks,
            flattenForms: _flattenForms,
          ),
        );
        final outMb = (result.outputBytes ?? 0) / (1024 * 1024);
        await repo.updateJob(
          job.copyWith(
            id: id,
            status: 'done',
            outputPaths: result.outputPaths,
            progress: 1,
            finishedAt: DateTime.now(),
          ),
        );
        final reached = targetMb == null || outMb <= targetMb;
        setState(() {
          _results.add(
            _FileResult(
              name: file.name,
              inMb: file.bytes / (1024 * 1024),
              outMb: outMb,
              targetReached: reached,
              output: result.primaryOutputPath,
              warnings: result.warnings,
            ),
          );
          _progress = ++done / _files.length;
        });
      } catch (e) {
        await repo.updateJob(
          job.copyWith(
            id: id,
            status: 'failed',
            errorMessage: '$e',
            progress: 0,
            finishedAt: DateTime.now(),
          ),
        );
        setState(() {
          _results.add(
            _FileResult(name: file.name, inMb: file.bytes / (1024 * 1024), error: '$e'),
          );
          _progress = ++done / _files.length;
        });
      }
    }
    final anyError = _results.any((r) => r.error != null);
    final anyWarning = _results.any((r) => r.error == null && !r.targetReached);
    setState(() {
      _running = false;
      _status = anyError ? CompressStatus.error : anyWarning ? CompressStatus.warning : CompressStatus.success;
    });
  }

  @override
  Widget build(BuildContext context) {
    final target = _targetMb;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Perkecil ukuran PDF. Mode Structural (lossless, struktur dokumen) atau Lossy (rasterisasi gambar; bisa menurunkan ketajaman).',
          ),
          const SizedBox(height: 12),
          DropTarget(
            onDragEntered: (_) => setState(() => _dragging = true),
            onDragExited: (_) => setState(() => _dragging = false),
            onDragDone: _onDrop,
            child: Container(
              height: 100,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _dragging
                    ? Colors.blue.withValues(alpha: 0.08)
                    : Colors.grey.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _dragging ? Colors.blue : Colors.grey.shade300,
                ),
              ),
              child: Center(
                child: Text(
                  _files.isEmpty
                      ? 'Drag & drop PDF di sini (banyak file) atau klik tombol di bawah'
                      : '${_files.length} file dipilih (${fmtBytes(_files.fold<int>(0, (n, f) => n + f.bytes))})',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _running ? null : _pick,
                icon: const Icon(Icons.upload_file),
                label: const Text('Pilih File'),
              ),
              FilledButton.icon(
                onPressed: _running ? null : _pickFolder,
                icon: const Icon(Icons.folder_open),
                label: const Text('Pilih Folder (batch)'),
              ),
              if (_files.isNotEmpty)
                TextButton.icon(
                  onPressed: _running ? null : () => setState(() => _files = []),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Bersihkan'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'structural', label: Text('Structural (Lossless)')),
                    ButtonSegment(value: 'lossy', label: Text('Lossy (Raster)')),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => setState(() => _mode = s.first),
                ),
              ),
              const SizedBox(width: 12),
              const Text('Profil:'),
              const SizedBox(width: 8),
              ...['low', 'medium', 'high', 'ultra'].map(
                (p) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(p.toUpperCase()),
                    selected: _preset == p,
                    onSelected: (v) => setState(() => _preset = p),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Target ukuran (best-effort):'),
              const SizedBox(width: 8),
              SizedBox(
                width: 90,
                child: TextField(
                  controller: _targetCtrl,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<String>(
                value: _unit,
                items: const [
                  DropdownMenuItem(value: 'KB', child: Text('KB')),
                  DropdownMenuItem(value: 'MB', child: Text('MB')),
                ],
                onChanged: (u) => setState(() => _unit = u ?? 'MB'),
              ),
              if (_unit == 'KB' && target != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    '≈ ${target.toStringAsFixed(2)} MB',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _removeBookmarks,
            onChanged: (v) => setState(() => _removeBookmarks = v ?? false),
            title: const Text('Hapus bookmark'),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          CheckboxListTile(
            value: _flattenForms,
            onChanged: (v) => setState(() => _flattenForms = v ?? false),
            title: const Text('Flatten form (ubah jadi teks statis)'),
            dense: true,
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _running || _files.isEmpty ? null : _run,
            icon: const Icon(Icons.compress),
            label: Text('Kompres ${_files.length} File'),
          ),
          if (_running)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            ),
          if (_results.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text('Hasil per file:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            ..._results.map(
              (r) => Card(
                margin: const EdgeInsets.only(bottom: 4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            r.error != null
                                ? Icons.error_outline
                                : r.targetReached
                                    ? Icons.check_circle_outline
                                    : Icons.warning_amber_rounded,
                            size: 20,
                            color: r.error != null
                                ? Colors.red
                                : r.targetReached
                                    ? Colors.green
                                    : Colors.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              r.error != null
                                  ? '${r.name} - gagal: ${r.error}'
                                  : '${r.name} - ${r.inMb.toStringAsFixed(2)} MB → ${r.outMb!.toStringAsFixed(2)} MB '
                                      '(${_savingPct(r.inMb, r.outMb!)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (r.output != null)
                            TextButton(
                              onPressed: () => OpenFilex.open(r.output!),
                              child: const Text('Buka'),
                            ),
                        ],
                      ),
                      if (r.warnings.isNotEmpty)
                        const Text(
                          'Detail backend tersedia di History (riwayat job).',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          if (_message != null && _results.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    _status == CompressStatus.error
                        ? Icons.error_outline
                        : _status == CompressStatus.success
                            ? Icons.check_circle_outline
                            : Icons.warning_amber_rounded,
                    color: _status == CompressStatus.error
                        ? Colors.red
                        : _status == CompressStatus.success
                            ? Colors.green
                            : Colors.amber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _status == CompressStatus.error
                            ? Colors.red
                            : _status == CompressStatus.success
                                ? Colors.green[800]
                                : Colors.amber[800],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          const Text(
            'Profil lossy: Low 150 DPI/80, Medium 120/60, High 96/40, Ultra 72/20 (lebih agresif, ketajaman turun). Target ukuran best-effort; bila belum tercapai akan muncul peringatan amber (bukan error).',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  String _savingPct(double inMb, double outMb) {
    final pct = ((inMb - outMb) / inMb * 100).clamp(0, 100);
    return 'hemat ${pct.toStringAsFixed(1)}%';
  }
}
class RotateTool extends StatefulWidget {
  const RotateTool({super.key});
  @override
  State<RotateTool> createState() => _RotateToolState();
}

class _RotateToolState extends State<RotateTool> {
  FileItem? _file;
  bool _running = false;
  String? _message;
  bool _error = false;
  final _rulesCtrl = TextEditingController(text: '1:cw90');

  Future<void> _pick() async {
    final picked = await pickPdfFiles();
    if (picked.isNotEmpty) setState(() => _file = picked.first);
  }

  Future<void> _run() async {
    if (_file == null) {
      setState(() { _message = 'Pilih satu file PDF.'; _error = true; });
      return;
    }
    final rotations = <PageRotation>[];
    for (final part in _rulesCtrl.text.split(',')) {
      final bits = part.trim().split(':');
      if (bits.length != 2) continue;
      final n = int.tryParse(bits[0].trim());
      if (n == null || n < 1) continue;
      final a = bits[1].trim();
      RotationAngle? angle;
      if (a == 'cw90') {
        angle = RotationAngle.cw90;
      } else if (a == 'cw180') {
        angle = RotationAngle.cw180;
      } else if (a == 'cw270') {
        angle = RotationAngle.cw270;
      }
      if (angle != null) rotations.add(PageRotation(pageNumber: n, angle: angle));
    }
    if (rotations.isEmpty) {
      setState(() { _message = 'Masukkan aturan rotasi (mis. 1:cw90,2:cw180).'; _error = true; });
      return;
    }
    setState(() { _running = true; _message = null; _error = false; });
    final outDir = await defaultOutputDir();
    final outPath = p.join(outDir, '${p.basenameWithoutExtension(_file!.path)}_rotated_${DateTime.now().millisecondsSinceEpoch}.pdf');
    try {
      final service = PdfServiceProvider.createDefault();
      await service.rotate(RotateRequest(inputPath: _file!.path, outputPath: outPath, rotations: rotations));
      setState(() { _message = 'Rotasi selesai: $outPath'; _error = false; });
    } catch (e) {
      setState(() { _message = 'Gagal: $e'; _error = true; });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Rotasi halaman sesuai aturan (mis. 1:cw90,2:cw180).'),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _running ? null : _pick, icon: const Icon(Icons.upload_file), label: const Text('Pilih File PDF')),
        TextField(controller: _rulesCtrl, decoration: const InputDecoration(labelText: 'Aturan rotasi', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _running || _file == null ? null : _run, icon: const Icon(Icons.refresh), label: const Text('Terapkan Rotasi')),
        const SizedBox(height: 8),
        if (_message != null)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(_message!, style: TextStyle(color: _error ? Colors.red : Colors.green[800]))),
      ]),
    );
  }
}

class ReorderTool extends StatefulWidget {
  const ReorderTool({super.key});
  @override
  State<ReorderTool> createState() => _ReorderToolState();
}

class _ReorderToolState extends State<ReorderTool> {
  FileItem? _file;
  bool _running = false;
  String? _message;
  bool _error = false;
  final _orderCtrl = TextEditingController(text: '1,2,3');

  Future<void> _pick() async {
    final picked = await pickPdfFiles();
    if (picked.isNotEmpty) setState(() => _file = picked.first);
  }

  Future<void> _run() async {
    if (_file == null) {
      setState(() { _message = 'Pilih satu file PDF.'; _error = true; });
      return;
    }
    final order = _orderCtrl.text
        .split(',')
        .map((s) => int.tryParse(s.trim()))
        .whereType<int>()
        .toList();
    if (order.isEmpty || order.any((p) => p < 1)) {
      setState(() { _message = 'Masukkan urutan halaman (mis. 1,2,3).'; _error = true; });
      return;
    }
    setState(() { _running = true; _message = null; _error = false; });
    final outDir = await defaultOutputDir();
    final outPath = p.join(outDir, '${p.basenameWithoutExtension(_file!.path)}_reordered_${DateTime.now().millisecondsSinceEpoch}.pdf');
    try {
      final service = PdfServiceProvider.createDefault();
      await service.reorder(ReorderRequest(inputPath: _file!.path, outputPath: outPath, newOrder: order));
      setState(() { _message = 'Urutan diubah: $outPath'; _error = false; });
    } catch (e) {
      setState(() { _message = 'Gagal: $e'; _error = true; });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Atur urutan halaman baru (mis. 1,2,3).'),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _running ? null : _pick, icon: const Icon(Icons.upload_file), label: const Text('Pilih File PDF')),
        TextField(controller: _orderCtrl, decoration: const InputDecoration(labelText: 'Urutan halaman', border: OutlineInputBorder())),
        const SizedBox(height: 12),
        FilledButton.icon(onPressed: _running || _file == null ? null : _run, icon: const Icon(Icons.sort), label: const Text('Terapkan Urutan')),
        const SizedBox(height: 8),
        if (_message != null)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text(_message!, style: TextStyle(color: _error ? Colors.red : Colors.green[800]))),
      ]),
    );
  }
}

class PagesEditTool extends StatefulWidget {
  const PagesEditTool({super.key});
  @override
  State<PagesEditTool> createState() => _PagesEditToolState();
}

class _PagesEditToolState extends State<PagesEditTool> {
  FileItem? _file;
  bool _dragging = false;
  bool _running = false;
  String _mode = 'delete'; // delete | extract
  String? _message;
  bool _error = false;
  String? _outPath;
  final _pagesCtrl = TextEditingController(text: '2,5,7-9');

  @override
  void dispose() {
    _pagesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = await pickPdfFiles();
    if (picked.isNotEmpty) {
      setState(() {
        _file = picked.first;
        _outPath = null;
        _message = null;
      });
    }
  }

  void _onDrop(DropDoneDetails d) {
    final path = d.files
        .map((f) => f.path)
        .firstWhere((x) => x.toLowerCase().endsWith('.pdf'), orElse: () => '');
    if (path.isEmpty) return;
    final f = File(path);
    setState(() {
      _dragging = false;
      _file = FileItem(path, f.existsSync() ? f.lengthSync() : 0);
      _outPath = null;
      _message = null;
    });
  }

  List<int> _expand(String input, int maxPage) {
    final seen = <int>{};
    final out = <int>[];
    void add(int p) {
      if (p >= 1 && p <= maxPage && seen.add(p)) out.add(p);
    }

    for (final part in input.split(',')) {
      final t = part.trim();
      if (t.isEmpty) continue;
      if (t.contains('-')) {
        final bits = t.split('-');
        final start = int.tryParse(bits[0].trim()) ?? 0;
        final end = int.tryParse(bits[1].trim()) ?? start;
        for (var i = start; i <= end; i++) {
          add(i);
        }
      } else {
        add(int.tryParse(t) ?? 0);
      }
    }
    return out;
  }

  Future<void> _run() async {
    if (_file == null) {
      setState(() {
        _message = 'Pilih satu file PDF.';
        _error = true;
      });
      return;
    }
    setState(() {
      _running = true;
      _message = null;
      _error = false;
      _outPath = null;
    });
    final repo = context.read<JobRepository>();
    JobRecord? job;
    int? id;
    try {
      final service = PdfServiceProvider.createDefault();
      final info = await service.getInfo(_file!.path);
      final total = info.pageCount;
      final wanted = _expand(_pagesCtrl.text, total);
      final wantedSet = wanted.toSet();
      final newOrder = _mode == 'delete'
          ? [for (var i = 1; i <= total; i++) if (!wantedSet.contains(i)) i]
          : wanted;
      if (newOrder.isEmpty) {
        setState(() {
          _message = _mode == 'delete'
              ? 'Semua halaman dihapus; hasil tidak boleh kosong. Kurangi halaman yang dihapus.'
              : 'Masukkan halaman yang akan diekstrak (mis. 2,5,7-9).';
          _error = true;
        });
        return;
      }
      job = JobRecord(
        type: _mode == 'delete' ? 'delete_pages' : 'extract_pages',
        status: 'running',
        inputPaths: [_file!.path],
        options: {'mode': _mode, 'pages': _pagesCtrl.text},
        createdAt: DateTime.now(),
        startedAt: DateTime.now(),
        progress: 0.3,
      );
      id = await repo.insertJob(job);
      final outPath = p.join(
        await defaultOutputDir(),
        '${p.basenameWithoutExtension(_file!.path)}'
        '${_mode == 'delete' ? '_deleted' : '_extract'}'
        '_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );
      await service.reorder(
        ReorderRequest(
          inputPath: _file!.path,
          outputPath: outPath,
          newOrder: newOrder,
        ),
      );
      await repo.updateJob(
        job.copyWith(
          id: id,
          status: 'done',
          outputPaths: [outPath],
          progress: 1,
          finishedAt: DateTime.now(),
        ),
      );
      setState(() {
        _outPath = outPath;
        _message = '${_mode == 'delete' ? 'Hapus' : 'Ekstrak'} ${newOrder.length} halaman -> $outPath';
        _error = false;
      });
    } catch (e) {
      if (job != null) {
        await repo.updateJob(
          job.copyWith(
            id: id,
            status: 'failed',
            errorMessage: '$e',
            progress: 0,
            finishedAt: DateTime.now(),
          ),
        );
      }
      setState(() {
        _message = 'Gagal: $e';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final delete = _mode == 'delete';
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Hapus halaman atau ekstrak halaman terpilih ke PDF baru.'),
          const SizedBox(height: 12),
          DropTarget(
            onDragEntered: (_) => setState(() => _dragging = true),
            onDragExited: (_) => setState(() => _dragging = false),
            onDragDone: _onDrop,
            child: Container(
              height: 100,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _dragging
                    ? (delete ? Colors.red : Colors.teal).withValues(alpha: 0.08)
                    : Colors.grey.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _dragging
                      ? (delete ? Colors.red : Colors.teal)
                      : Colors.grey.shade300,
                ),
              ),
              child: Center(
                child: Text(
                  _file == null
                      ? 'Drag & drop 1 PDF di sini atau klik Pilih File'
                      : 'Dipilih: ${_file!.name} (${fmtBytes(_file!.bytes)})',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _running ? null : _pick,
                icon: const Icon(Icons.upload_file),
                label: const Text('Pilih File PDF'),
              ),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'delete', label: Text('Hapus')),
                  ButtonSegment(value: 'extract', label: Text('Ekstrak')),
                ],
                selected: {_mode},
                onSelectionChanged:
                    _running ? null : (s) => setState(() => _mode = s.first),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  controller: _pagesCtrl,
                  decoration: InputDecoration(
                    labelText: delete
                        ? 'Halaman yang dihapus (mis. 2,5,7-9)'
                        : 'Halaman yang diekstrak (mis. 2,5,7-9)',
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: _running || _file == null ? null : _run,
                icon: Icon(delete ? Icons.delete_sweep : Icons.content_cut),
                label: Text(delete ? 'Hapus Halaman' : 'Ekstrak Halaman'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_running) const LinearProgressIndicator(),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    _error ? Icons.error_outline : Icons.check_circle_outline,
                    color: _error ? Colors.red : Colors.green[800],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _message!,
                      style: TextStyle(color: _error ? Colors.red : Colors.green[800]),
                    ),
                  ),
                  if (!_error && _outPath != null)
                    TextButton(
                      onPressed: () => OpenFilex.open(_outPath!),
                      child: const Text('Buka file'),
                    ),
                ],
              ),
            ),
          const Spacer(),
          const Text(
            'Format: nomor halaman dipisah koma, rentang dengan - (mis. 2,5,7-9). '
            'Hapus: halaman lainnya dipertahankan. Ekstrak: hanya halaman terpilih yang masuk PDF baru.',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class PdfToWordTool extends StatefulWidget {
  const PdfToWordTool({super.key});
  @override
  State<PdfToWordTool> createState() => _PdfToWordToolState();
}

class _PdfToWordToolState extends State<PdfToWordTool> {
  FileItem? _file;
  bool _dragging = false;
  bool _running = false;
  String? _message;
  bool _error = false;
  

  Future<void> _pick() async {
    final picked = await pickPdfFiles();
    if (picked.isNotEmpty) setState(() => _file = picked.first);
  }

  void _onDrop(DropDoneDetails d) {
    final path = d.files
        .map((f) => f.path)
        .firstWhere((p) => p.toLowerCase().endsWith('.pdf'), orElse: () => '');
    if (path.isEmpty) return;
    final f = File(path);
    setState(() {
      _dragging = false;
      _file = FileItem(path, f.existsSync() ? f.lengthSync() : 0);
    });
  }

  Future<void> _run() async {
    if (_file == null) {
      setState(() {
        _message = 'Pilih satu file PDF.';
        _error = true;
      });
      return;
    }
    setState(() {
      _running = true;
      _message = null;
      _error = false;
    });
    final repo = context.read<JobRepository>();
    final outDir = await defaultOutputDir();
    final outPath = p.join(
      outDir,
      '${p.basenameWithoutExtension(_file!.path)}_converted.docx',
    );
    final soffice = await LibreOfficePdfToWordBackend.detectSofficePath();
    final job = JobRecord(
      type: 'pdf_to_word',
      status: 'running',
      inputPaths: [_file!.path],
      options: {'mode': soffice != null ? 'libreoffice_backend' : 'extract_text_best_effort'},
      createdAt: DateTime.now(),
      startedAt: DateTime.now(),
      progress: 0.1,
    );
    final id = await repo.insertJob(job);
    try {
      String result;
      String modeNote;
      if (soffice != null) {
        final r = await LibreOfficePdfToWordBackend.convert(
          ConvertToDocxRequest(inputPath: _file!.path, outputPath: outPath),
        );
        result = r.primaryOutputPath;
        modeNote = 'via LibreOffice (backend eksternal)';
      } else {
        result = await PdfToWordFallback.convertExtractTextToDocx(
          inputPath: _file!.path,
          outputPath: outPath,
        );
        modeNote = 'fallback ekstrak teks (best-effort, tanpa layout/gambar; butuh LibreOffice/soffice untuk konversi penuh)';
      }
      await repo.updateJob(
        job.copyWith(
          id: id,
          status: 'done',
          outputPaths: [result],
          progress: 1,
          finishedAt: DateTime.now(),
        ),
      );
      setState(() {
        _message = 'Berhasil ($modeNote): $result';
        _error = false;
      });
    } catch (e) {
      await repo.updateJob(
        job.copyWith(
          id: id,
          status: 'failed',
          errorMessage: '$e',
          progress: 0,
          finishedAt: DateTime.now(),
        ),
      );
      setState(() {
        _message = 'Gagal: $e';
        _error = true;
      });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: Colors.amber),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Konversi butuh backend eksternal untuk hasil penuh: app memakai LibreOffice (soffice) bila tersedia. Jika tidak tersedia, app memakai fallback ekstrak teks (best-effort, tanpa layout/gambar; PDF scan butuh OCR).',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          DropTarget(
            onDragEntered: (_) => setState(() => _dragging = true),
            onDragExited: (_) => setState(() => _dragging = false),
            onDragDone: _onDrop,
            child: Container(
              height: 100,
              width: double.infinity,
              decoration: BoxDecoration(
                color: _dragging
                    ? Colors.green.withValues(alpha: 0.08)
                    : Colors.grey.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _dragging ? Colors.green : Colors.grey.shade300,
                ),
              ),
              child: Center(
                child: Text(
                  _file == null
                      ? 'Drag & drop 1 PDF di sini atau klik Pilih File'
                      : 'Dipilih: ${_file!.name} (${fmtBytes(_file!.bytes)})',
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton.icon(
                onPressed: _running ? null : _pick,
                icon: const Icon(Icons.upload_file),
                label: const Text('Pilih File PDF'),
              ),
              const SizedBox(width: 12),
              FilledButton.icon(
                onPressed: _running || _file == null ? null : _run,
                icon: const Icon(Icons.description),
                label: const Text('Convert ke DOCX (Beta)'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_running) const LinearProgressIndicator(),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(
                    _error ? Icons.error_outline : Icons.check_circle_outline,
                    color: _error ? Colors.red : Colors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _error ? Colors.red : Colors.green[800],
                      ),
                    ),
                  ),
                  if (!_error)
                    TextButton(
                      onPressed: () =>
                          OpenFilex.open(_message!.split(': ').last),
                      child: const Text('Buka file'),
                    ),
                ],
              ),
            ),
          const Spacer(),
        ],
      ),
    );
  }
}

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});
  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  String _type = '';
  String _status = '';

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<JobRepository>();
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'History',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              DropdownButton<String>(
                value: _type,
                items: const [
                  DropdownMenuItem(value: '', child: Text('Semua tipe')),
                  DropdownMenuItem(value: 'merge', child: Text('Merge')),
                  DropdownMenuItem(value: 'split', child: Text('Split')),
                  DropdownMenuItem(
                    value: 'pdf_to_word',
                    child: Text('PDF ke Word'),
                  ),
                ],
                onChanged: (v) => setState(() => _type = v ?? ''),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _status,
                items: const [
                  DropdownMenuItem(value: '', child: Text('Semua status')),
                  DropdownMenuItem(value: 'done', child: Text('Selesai')),
                  DropdownMenuItem(value: 'failed', child: Text('Gagal')),
                  DropdownMenuItem(value: 'running', child: Text('Proses')),
                ],
                onChanged: (v) => setState(() => _status = v ?? ''),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: FutureBuilder<List<JobRecord>>(
              future: repo.getHistory(
                type: _type.isEmpty ? null : _type,
                status: _status.isEmpty ? null : _status,
              ),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snap.data!;
                if (items.isEmpty) {
                  return const Center(child: Text('Belum ada riwayat.'));
                }
                return ListView.separated(
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final j = items[i];
                    final name = j.inputPaths.isNotEmpty
                        ? p.basename(j.inputPaths.first)
                        : j.type;
                    final out = j.outputPaths.isNotEmpty
                        ? j.outputPaths.first
                        : null;
                    return ListTile(
                      leading: Icon(_iconFor(j.type)),
                      title: Text('$name  •  ${_labelType(j.type)}'),
                      subtitle: Text(
                        '${DateFormat('dd MMM yyyy HH:mm').format(j.createdAt)} • ${j.status}${j.errorMessage != null ? ' • ${j.errorMessage}' : ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: Wrap(
                        spacing: 4,
                        children: [
                          if (out != null)
                            IconButton(
                              tooltip: 'Buka hasil',
                              icon: const Icon(Icons.open_in_new),
                              onPressed: () => OpenFilex.open(out),
                            ),
                          IconButton(
                            tooltip: 'Hapus',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              await repo.deleteJob(j.id!);
                              setState(() {});
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'merge':
        return Icons.merge_type;
      case 'split':
        return Icons.call_split;
      case 'pdf_to_word':
        return Icons.description;
      default:
        return Icons.picture_as_pdf;
    }
  }

  String _labelType(String type) {
    switch (type) {
      case 'merge':
        return 'Merge';
      case 'split':
        return 'Split';
      case 'delete_pages':
        return 'Hapus Halaman';
      case 'extract_pages':
        return 'Ekstrak Halaman';
      case 'pdf_to_word':
        return 'PDF ke Word';
      default:
        return type;
    }
  }
}

class SettingsTab extends StatefulWidget {
  const SettingsTab({super.key});
  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final _outCtrl = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _outCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(JobRepository repo) async {
    if (_loaded) return;
    final dir = await repo.getSetting('output_dir') ?? await defaultOutputDir();
    _outCtrl.text = dir;
    _loaded = true;
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.watch<JobRepository>();
    return FutureBuilder(
      future: _load(repo),
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Settings',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _outCtrl,
                decoration: InputDecoration(
                  labelText: 'Folder output default',
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.folder_open),
                    onPressed: () async {
                      final picked = await FilePicker.platform
                          .getDirectoryPath();
                      if (picked != null) {
                        _outCtrl.text = picked;
                        await repo.setSetting('output_dir', picked);
                        setState(() {});
                      }
                    },
                  ),
                ),
                onSubmitted: (v) async {
                  await repo.setSetting('output_dir', v);
                },
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await repo.setSetting('output_dir', _outCtrl.text);
                  if (!mounted) return;
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Pengaturan disimpan.')),
                  );
                },
                icon: const Icon(Icons.save),
                label: const Text('Simpan'),
              ),
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 8),
              const Text(
                'Tentang',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'PDF Toolkit — Flutter + SQLite, lokal/offline. Mendukung Merge, Split, PDF→Word (best-effort/beta).',
              ),
              const SizedBox(height: 8),
              const Text(
                'Catatan: konversi PDF→Word mengekstrak teks (bukan layout-preserving). Lisensi Syncfusion perlu dikonfirmasi untuk rilis produksi.',
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        );
      },
    );
  }
}















