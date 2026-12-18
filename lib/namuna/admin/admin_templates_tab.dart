// lib/namuna/admin/admin_templates_tab.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../ui/app_theme.dart';
import '../../ui/common.dart';
import '../../ui/dialogs.dart';
import '../namuna_cards.dart';
import '../namuna_detail_page.dart';
import '../namuna_models.dart';
import '../namuna_repo.dart';
import '../namuna_upload_dialog.dart';
import 'admin_dialogs.dart';
import 'admin_repo.dart';

/// Ҷадвали «Намунаҳо»: бор кардан, таҳрир, пинҳон, иваз кардани файл, нест.
class AdminTemplatesTab extends StatefulWidget {
  const AdminTemplatesTab({
    required this.categories,
    required this.templates,
    super.key,
  });
  final List<DocCategory> categories;
  final List<DocTemplate> templates;

  @override
  State<AdminTemplatesTab> createState() => _AdminTemplatesTabState();
}

class _AdminTemplatesTabState extends State<AdminTemplatesTab> {
  String? categoryId;
  String query = '';

  String categoryTitle(String id) =>
      widget.categories.where((c) => c.id == id).firstOrNull?.title ?? 'Дигар';

  List<DocTemplate> get visible => [
    for (final t in widget.templates)
      if ((categoryId == null || t.categoryId == categoryId) && t.matches(query))
        t,
  ];

  Future<void> upload() async {
    if (widget.categories.isEmpty) {
      message(context, 'Аввал категория созед.');
      return;
    }
    final ok = await showNamunaUpload(
      context,
      widget.categories,
      categoryId: categoryId,
    );
    if (ok && mounted) message(context, 'Намуна бор шуд.');
  }

  Future<void> edit(DocTemplate t) async {
    final form = await showTemplateDialog(context, t, widget.categories);
    if (form == null || !mounted) return;
    await runAction(
      context,
      () => AdminRepo.updateTemplate(
        t,
        categoryId: form.categoryId,
        title: form.title,
        description: form.description,
        dueDate: form.due,
        published: form.published,
      ),
    );
  }

  Future<void> replaceFile(DocTemplate t) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: DocKind.extensions,
      withData: true,
    );
    final f = result?.files.firstOrNull;
    final bytes = f?.bytes;
    if (f == null || bytes == null || !mounted) return;
    await runAction(context, () async {
      await AdminRepo.replaceFile(t, f.name, bytes);
      if (mounted) message(context, 'Файли «${t.title}» иваз шуд.');
    });
  }

  Future<void> remove(DocTemplate t) async {
    final ok = await confirm(
      context,
      'Нест кардани намуна',
      '«${t.title}» барои ҳамаи омӯзгорон нест карда мешавад.',
    );
    if (ok && mounted) {
      await runAction(context, () => NamunaRepo.deleteTemplate(t));
    }
  }

  void preview(DocTemplate t) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => NamunaDetailPage(
        template: t,
        categoryTitle: categoryTitle(t.categoryId),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final list = visible;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Ҷустуҷӯи намуна',
                ),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: upload,
              icon: const Icon(Icons.upload_rounded),
              label: const Text('Бор кардани намуна'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('Ҳама ${widget.templates.length}'),
              selected: categoryId == null,
              onSelected: (_) => setState(() => categoryId = null),
            ),
            for (final c in widget.categories)
              ChoiceChip(
                label: Text(c.title),
                selected: categoryId == c.id,
                onSelected: (_) => setState(
                  () => categoryId = categoryId == c.id ? null : c.id,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Намуна нест.', textAlign: TextAlign.center),
          ),
        for (final t in list) _row(context, t),
      ],
    );
  }

  Widget _row(BuildContext context, DocTemplate t) {
    final excel = t.kind.isExcel;
    final due = t.dueDate;
    final info = [
      categoryTitle(t.categoryId),
      t.kind.label,
      '${(t.size / 1024).round()} КБ',
      if (due != null) 'то ${shortDate(due)}',
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => preview(t),
        leading: Icon(
          t.kind.isPdf
              ? Icons.picture_as_pdf_rounded
              : excel
              ? Icons.table_chart_rounded
              : Icons.description_rounded,
          color: (t.kind.isPdf
                  ? Tones.red
                  : excel
                  ? Tones.teal
                  : Tones.blue)
              .fg(context),
        ),
        title: Text(
          t.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: t.published
                ? null
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        subtitle: Text(info.join(' · ')),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: t.published ? 'Намоён' : 'Пинҳон',
              child: Switch(
                value: t.published,
                onChanged: (v) =>
                    runAction(context, () => AdminRepo.setPublished(t, v)),
              ),
            ),
            PopupMenuButton<int>(
              tooltip: 'Амалҳо',
              onSelected: (v) {
                if (v == 0) {
                  edit(t);
                } else if (v == 1) {
                  replaceFile(t);
                } else if (v == 2) {
                  preview(t);
                } else {
                  remove(t);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 0, child: Text('Таҳрир')),
                PopupMenuItem(value: 1, child: Text('Иваз кардани файл')),
                PopupMenuItem(value: 2, child: Text('Пешнамоиш')),
                PopupMenuItem(value: 3, child: Text('Нест кардан')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
