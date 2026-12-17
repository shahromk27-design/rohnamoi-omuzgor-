// lib/ui/tpl/upload_dialog.dart
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../content/section_groups.dart';
import '../../office_tpl/placeholders.dart';
import '../../office_tpl/template_store.dart';
import '../app_theme.dart';

/// «+ Бор кардани намуна» (танҳо admin ва ёрдамчӣ).
/// Файли Word/Excel интихоб мешавад, ҷойҳои {{…}} ва ___ ёфта мешаванд,
/// ном ва гурӯҳ навишта мешавад → намуна нигоҳ дошта мешавад.
Future<UploadedTemplate?> showUploadDialog(BuildContext context) =>
    showDialog<UploadedTemplate>(
      context: context,
      builder: (_) => const _UploadDialog(),
    );

class _UploadDialog extends StatefulWidget {
  const _UploadDialog();
  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  final title = TextEditingController();
  String? fileName;
  Uint8List? bytes;
  TplKind? kind;
  List<String> fields = const [];
  int group = 2; // «Ҳуҷҷатҳои расмӣ»
  String? error, titleError;
  bool busy = false;

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Future<void> pick() async {
    setState(() {
      error = null;
      busy = true;
    });
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['docx', 'xlsx'],
        withData: true,
      );
      final file = result?.files.single;
      final data = file?.bytes;
      if (file == null || data == null) return;
      final (k, f) = TemplateStore.inspect(file.name, data);
      setState(() {
        fileName = file.name;
        bytes = data;
        kind = k;
        fields = f;
        if (title.text.trim().isEmpty) {
          title.text = file.name.replaceAll(
            RegExp(r'\.(docx|xlsx)$', caseSensitive: false),
            '',
          );
        }
      });
    } on FormatException catch (e) {
      setState(() => error = e.message);
    } catch (_) {
      setState(() => error = 'Файлро хондан имкон надошт.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    setState(() {
      titleError = title.text.trim().length < 2
          ? 'Номи намунаро нависед'
          : null;
      error = bytes == null ? 'Аввал файли Word ё Excel интихоб кунед' : null;
    });
    if (titleError != null || error != null) return;
    setState(() => busy = true);
    try {
      final item = await TemplateStore.add(
        title: title.text,
        group: group,
        fileName: fileName!,
        data: bytes!,
      );
      if (mounted) Navigator.pop(context, item);
    } on FormatException catch (e) {
      setState(() => error = e.message);
    } catch (_) {
      setState(() => error = 'Нигоҳ доштани намуна имкон надошт.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final named = fields.where((f) => !f.startsWith(blankPrefix)).toList();
    final blanks = fields.length - named.length;
    return AlertDialog(
      title: const Text('Бор кардани намуна'),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Tones.blue.bg(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Ҳуҷҷатро дар Word ё Excel созед ва ҷойҳои пуркуниро ишора кунед:\n'
                  '• {{Ному насаб}}, {{Синф}}, {{Сана}} — майдонҳои номдор\n'
                  '• ___ (се хати поён) — ҷойи холӣ\n'
                  'Рангҳо, ҷадвалҳо ва формулаҳо айнан нигоҳ дошта мешаванд.',
                  style: TextStyle(
                    color: Tones.blue.fg(context),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: busy ? null : pick,
                icon: Icon(
                  fileName == null
                      ? Icons.upload_file_rounded
                      : Icons.swap_horiz_rounded,
                ),
                label: Text(
                  fileName == null
                      ? 'Интихоби файл (.docx / .xlsx)'
                      : 'Иваз кардани файл',
                ),
              ),
              if (fileName != null) ...[
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    kind == TplKind.xlsx
                        ? Icons.table_chart_rounded
                        : Icons.description_rounded,
                    color: (kind == TplKind.xlsx ? Tones.teal : Tones.blue).fg(
                      context,
                    ),
                    size: 32,
                  ),
                  title: Text(
                    fileName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    fields.isEmpty
                        ? 'Ҷойи пуркунӣ ёфт нашуд — ҳуҷҷат танҳо барои кушодан мешавад'
                        : 'Ёфт шуд: ${named.length} майдон${blanks > 0 ? ' ва $blanks ҷойи холӣ' : ''}',
                    style: TextStyle(
                      color: fields.isEmpty
                          ? Tones.amber.fg(context)
                          : Tones.teal.fg(context),
                    ),
                  ),
                ),
                if (named.isNotEmpty)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final f in named.take(20))
                        Chip(
                          label: Text(f, style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ),
                      if (named.length > 20)
                        Chip(label: Text('+${named.length - 20}')),
                    ],
                  ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: title,
                onChanged: (_) {
                  if (titleError != null) setState(() => titleError = null);
                },
                decoration: InputDecoration(
                  labelText: 'Номи намуна',
                  errorText: titleError,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: group,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Гурӯҳ'),
                items: [
                  for (final (i, g) in sectionGroups.indexed)
                    DropdownMenuItem(value: i, child: Text(g.$1)),
                  const DropdownMenuItem(value: -1, child: Text('Дигар')),
                ],
                onChanged: (v) => setState(() => group = v ?? group),
              ),
              if (error != null) ...[
                const SizedBox(height: 10),
                Text(
                  error!,
                  style: TextStyle(
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Бекор'),
        ),
        FilledButton(
          onPressed: busy ? null : save,
          child: const Text('Нигоҳ доштан'),
        ),
      ],
    );
  }
}
