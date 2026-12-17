// lib/ui/section_page.dart
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../data.dart';
import '../office.dart';
import '../learning/python_page.dart';
import '../learning/quiz_page.dart';
import '../learning/room_plan.dart';
import 'calendar_panel.dart';
import 'common.dart';
import 'dialogs.dart';
import 'editor_page.dart';
import 'library_page.dart';

class SectionPage extends StatefulWidget {
  const SectionPage(this.store, this.section, {super.key});
  final Workspace store;
  final Section section;
  @override
  State<SectionPage> createState() => _SectionPageState();
}

class _SectionPageState extends State<SectionPage> {
  String filter = '';
  String? kind;
  Section get section => widget.section;
  Future<void> edit({Record? record, String? template, String? source}) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditorPage(
          widget.store,
          section,
          record: record,
          initialKind: template,
          source: source,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  static const sources = <int, Map<String, String>>{
    10: {'Маркази дарёфт ва рушди истеъдодҳо': 'https://mjdri.tj/'},
    25: {
      'Китобхона ва китобҳои дарсии Вазорати маориф':
          'https://www.maorif.tj/index.php/libraries',
    },
    34: {
      'Дастури расмии Python': 'https://docs.python.org/3/tutorial/',
      'Python дар VS Code':
          'https://code.visualstudio.com/docs/python/python-tutorial',
    },
  };

  Future<void> importFile() => runAction(context, () async {
    final file = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['docx', 'xlsx'],
      withData: true,
    );
    if (file == null || !mounted) return;
    final selected = file.files.single;
    final extension = selected.extension?.toLowerCase();
    if (selected.bytes == null || !['docx', 'xlsx'].contains(extension)) return;
    final accepted = await confirm(
      context,
      'Ворид кардани мундариҷа',
      'Матни Word ё арзишҳои варақи якуми Excel ба нусхаи таҳриршаванда ворид мешаванд. Форматбандии аслӣ, тасвирҳо ва варақҳои дигар дар ин муҳаррир дастгирӣ намешаванд.',
    );
    if (!accepted || !mounted) return;
    await edit(
      template: section.kinds[extension == 'xlsx' ? 1 : 0],
      source: importOffice(selected.bytes!, extension!),
    );
  });

  @override
  Widget build(BuildContext context) {
    final records = widget.store.records
        .where(
          (r) =>
              r.section == section.id &&
              (kind == null || r.kind == kind) &&
              (r.title.toLowerCase().contains(filter) ||
                  r.asText().toLowerCase().contains(filter)),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          section.title,
          maxLines: 2,
          style: const TextStyle(fontSize: 17),
        ),
      ),
      body: CenteredList(
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(section.description),
                const SizedBox(height: 13),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => edit(template: kind),
                      icon: const Icon(Icons.add),
                      label: const Text('Сабти нав'),
                    ),
                    if (section.id == 37)
                      OutlinedButton.icon(
                        onPressed: importFile,
                        icon: const Icon(Icons.upload_file),
                        label: const Text('Кушодани Word / Excel'),
                      ),
                    if (section.id == 33)
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuizPage(widget.store),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                        icon: const Icon(Icons.quiz_outlined),
                        label: const Text('Гузаштани тест'),
                      ),
                    if (section.id == 34)
                      OutlinedButton.icon(
                        onPressed: () => Navigator.push<void>(
                          context,
                          MaterialPageRoute(builder: (_) => const PythonPage()),
                        ),
                        icon: const Icon(Icons.code),
                        label: const Text('Дарсҳои Python'),
                      ),
                    if (section.id == 25)
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  LibraryPage(widget.store, section),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                        icon: const Icon(Icons.local_library_outlined),
                        label: const Text('Китобҳо аз рӯи синф'),
                      ),
                    if (section.id == 32)
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RoomPlan(widget.store),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                        icon: const Icon(Icons.grid_4x4),
                        label: const Text('Нақшаи ҷойгиршавӣ'),
                      ),
                  ],
                ),
                if (section.id == 35)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'Майдонҳо ва формулаҳои расмӣ баъди ворид кардани нусхаи тасдиқшуда илова мешаванд.',
                    ),
                  ),
              ],
            ),
          ),
          if (section.id == 12) ...[
            const SizedBox(height: 12),
            CalendarPanel(
              widget.store,
              onOpen: () => edit(template: 'Чорабинӣ'),
            ),
          ],
          if (sources.containsKey(section.id)) ...[
            const SizedBox(height: 12),
            Panel(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final source in sources[section.id]!.entries)
                    ListTile(
                      leading: const Icon(Icons.link),
                      title: Text(source.key),
                      trailing: const Icon(Icons.open_in_new, size: 17),
                      onTap: () => runAction(
                        context,
                        () => openLink(Uri.parse(source.value)),
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (section.kinds.length > 1) ...[
            Wrap(
              spacing: 7,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('Ҳама'),
                  selected: kind == null,
                  onSelected: (_) => setState(() => kind = null),
                ),
                for (final name in section.kinds)
                  ChoiceChip(
                    label: Text(name),
                    selected: kind == name,
                    onSelected: (_) => setState(() => kind = name),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            onChanged: (value) =>
                setState(() => filter = value.trim().toLowerCase()),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Ҷустуҷӯи сабтҳо',
            ),
          ),
          const SizedBox(height: 12),
          if (records.isEmpty) const Panel(child: Text('Сабт ёфт нашуд.')),
          for (final item in records)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(iconFor(section.id), color: accent(context)),
                  title: Text(item.title),
                  subtitle: Text(
                    '${item.kind} · ${item.updated.substring(0, 10)}',
                  ),
                  onTap: () => edit(record: item),
                  trailing: IconButton(
                    tooltip: 'Нест кардани сабт',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => runAction(context, () async {
                      if (await confirm(
                        context,
                        'Нест кардани сабт',
                        item.title,
                      )) {
                        await widget.store.remove(item);
                        if (mounted) setState(() {});
                      }
                    }),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
