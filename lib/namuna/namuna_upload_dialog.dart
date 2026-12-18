// lib/namuna/namuna_upload_dialog.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'namuna_cards.dart';
import 'namuna_models.dart';
import 'namuna_repo.dart';

/// Равзанаи «Бор кардани намуна» (танҳо барои админ ва ёрдамчӣ).
/// Натиҷа: true — намуна бор шуд.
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
  final title = TextEditingController();
  final description = TextEditingController();
  late String? categoryId =
      widget.initialCategory ?? widget.categories.firstOrNull?.id;
  PlatformFile? file;
  DateTime? due;
  String? error;
  bool busy = false;

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['docx', 'xlsx'],
      withData: true,
    );
    final f = result?.files.firstOrNull;
    if (f == null) return;
    setState(() {
      file = f;
      error = null;
      if (title.text.trim().isEmpty) {
        title.text = f.name.replaceAll(RegExp(r'\.(docx|xlsx)$'), '');
      }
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
    final f = file;
    final bytes = f?.bytes;
    final problem = categoryId == null
        ? 'Категорияро интихоб кунед.'
        : title.text.trim().isEmpty
        ? 'Номи намунаро нависед.'
        : f == null || bytes == null
        ? 'Файли Word ё Excel-ро интихоб кунед.'
        : null;
    if (problem != null || f == null || bytes == null) {
      setState(() => error = problem);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await NamunaRepo.uploadTemplate(
        categoryId: categoryId!,
        title: title.text,
        fileName: f.name,
        bytes: bytes,
        description: description.text,
        dueDate: due,
      );
      if (mounted) Navigator.pop(context, true);
    } on FormatException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final d = due;
    return AlertDialog(
      title: const Text('Бор кардани намуна'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: categoryId,
                decoration: const InputDecoration(labelText: 'Категория'),
                items: [
                  for (final c in widget.categories)
                    DropdownMenuItem(value: c.id, child: Text(c.title)),
                ],
                onChanged: busy ? null : (v) => setState(() => categoryId = v),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: busy ? null : pick,
                icon: const Icon(Icons.attach_file_rounded),
                label: Text(
                  file?.name ?? 'Интихоби файл (.docx ё .xlsx)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: title,
                enabled: !busy,
                decoration: const InputDecoration(labelText: 'Номи намуна'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                enabled: !busy,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Шарҳ барои омӯзгорон (ихтиёрӣ)',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      d == null ? 'Мӯҳлат нест' : 'Мӯҳлат: то ${shortDate(d)}',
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
