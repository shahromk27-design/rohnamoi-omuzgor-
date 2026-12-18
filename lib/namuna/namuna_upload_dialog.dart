// lib/namuna/namuna_upload_dialog.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'namuna_cards.dart';
import 'namuna_models.dart';
import 'namuna_repo.dart';

/// Равзанаи «Бор кардани намуна» (танҳо барои админ ва ёрдамчӣ).
/// Якчанд файлро якбора интихоб кардан мумкин аст: Word (.docx, .doc),
/// Excel (.xlsx, .xls) ва PDF. Номи ҳар намуна аз номи файл гирифта мешавад.
/// Натиҷа: true — ақаллан як намуна бор шуд.
Future<bool> showNamunaUpload(
  BuildContext context,
  List<DocCategory> categories, {
  String? categoryId,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _UploadDialog(categories, categoryId),
    ) ??
    false;

class _UploadDialog extends StatefulWidget {
  const _UploadDialog(this.categories, this.initialCategory);
  final List<DocCategory> categories;
  final String? initialCategory;
  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  /// Номи намуна (танҳо вақте ки як файл интихоб шудааст).
  final title = TextEditingController();
  late String? categoryId =
      widget.initialCategory ?? widget.categories.firstOrNull?.id;
  List<PlatformFile> files = const [];
  DateTime? due;
  String? error;
  String? progress;
  bool busy = false;

  static String nameOf(String fileName) =>
      fileName.replaceAll(RegExp(r'\.[A-Za-z0-9]+$'), '').trim();

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: DocKind.extensions,
      allowMultiple: true,
      withData: true,
    );
    final picked = [
      for (final f in result?.files ?? const <PlatformFile>[])
        if (f.bytes != null && DocKind.fromFileName(f.name) != null) f,
    ];
    if (picked.isEmpty) return;
    setState(() {
      files = picked;
      error = null;
      title.text = picked.length == 1 ? nameOf(picked.first.name) : '';
    });
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: due ?? now.add(const Duration(days: 7)),
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 366)),
    );
    if (d != null) setState(() => due = d);
  }

  Future<void> upload() async {
    final category = categoryId;
    if (category == null) {
      setState(() => error = 'Категорияро интихоб кунед.');
      return;
    }
    if (files.isEmpty) {
      setState(() => error = 'Файлҳоро интихоб кунед.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    var done = 0;
    final failed = <String>[];
    for (final (i, f) in files.indexed) {
      if (mounted) setState(() => progress = '${i + 1} / ${files.length}');
      final name = files.length == 1 && title.text.trim().isNotEmpty
          ? title.text.trim()
          : nameOf(f.name);
      try {
        await NamunaRepo.uploadTemplate(
          categoryId: category,
          title: name.isEmpty ? 'Намуна' : name,
          fileName: f.name,
          bytes: f.bytes!,
          dueDate: due,
        );
        done++;
      } on FormatException {
        failed.add(f.name);
      }
    }
    if (!mounted) return;
    if (failed.isEmpty) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      busy = false;
      progress = null;
      files = [
        for (final f in files)
          if (failed.contains(f.name)) f,
      ];
      error =
          '$done бор шуд, ${failed.length} бор нашуд: ${failed.join(', ')}. '
          'Интернетро санҷед ва боз «Бор кардан»-ро пахш кунед.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = due;
    final label = files.isEmpty
        ? 'Интихоби файлҳо (Word, Excel, PDF)'
        : files.length == 1
        ? files.first.name
        : '${files.length} файл интихоб шуд';
    return AlertDialog(
      title: const Text('Бор кардани намуна'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Категория'),
                items: [
                  for (final c in widget.categories)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text(c.title, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: busy ? null : (v) => setState(() => categoryId = v),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: busy ? null : pick,
                  icon: const Icon(Icons.attach_file_rounded),
                  label: Text(label, overflow: TextOverflow.ellipsis),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Якчанд файлро якбора интихоб кардан мумкин аст (Ctrl + пахш).',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              if (files.length == 1) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: title,
                  enabled: !busy,
                  decoration: const InputDecoration(labelText: 'Номи намуна'),
                ),
              ],
              if (files.length > 1) ...[
                const SizedBox(height: 10),
                for (final f in files.take(8))
                  Text(
                    '• ${nameOf(f.name)}  (${DocKind.fromFileName(f.name)?.label ?? ''})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                if (files.length > 8)
                  Text(
                    '… ва боз ${files.length - 8}',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
              ],
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      d == null
                          ? 'Мӯҳлат нест (ихтиёрӣ)'
                          : 'Мӯҳлат: то ${shortDate(d)}',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  if (d != null)
                    IconButton(
                      tooltip: 'Хориҷ кардани мӯҳлат',
                      onPressed: busy ? null : () => setState(() => due = null),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  TextButton.icon(
                    onPressed: busy ? null : pickDate,
                    icon: const Icon(Icons.event_rounded),
                    label: const Text('Мӯҳлат'),
                  ),
                ],
              ),
              if (progress != null) Text('Бор шуда истодааст: $progress'),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(error!, style: TextStyle(color: scheme.error)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: const Text('Бекор кардан'),
        ),
        FilledButton.icon(
          onPressed: busy ? null : upload,
          icon: busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cloud_upload_rounded),
          label: const Text('Бор кардан'),
        ),
      ],
    );
  }
}
