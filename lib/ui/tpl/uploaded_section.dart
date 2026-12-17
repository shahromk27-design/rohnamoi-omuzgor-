// lib/ui/tpl/uploaded_section.dart
import 'package:flutter/material.dart';
import '../../content/section_groups.dart';
import '../../office_tpl/filled_store.dart';
import '../../office_tpl/roles.dart';
import '../../office_tpl/template_store.dart';
import '../app_theme.dart';
import '../common.dart';
import '../dialogs.dart';
import 'tpl_fill_page.dart';
import 'upload_dialog.dart';

/// Қисми «Намунаҳои боршуда» ва «Ҳуҷҷатҳои пуркардаи ман» дар саҳифаи «Намунаҳо».
/// Тугмаи «+ Бор кардани намуна» танҳо ба admin ва ёрдамчӣ намоён аст.
class UploadedSection extends StatefulWidget {
  const UploadedSection({required this.query, required this.group, super.key});
  final String query;

  /// Филтри гурӯҳ аз «Намунаҳо» (null — ҳама).
  final int? group;
  @override
  State<UploadedSection> createState() => _UploadedSectionState();
}

class _UploadedSectionState extends State<UploadedSection> {
  List<UploadedTemplate> templates = const [];
  List<FilledDoc> filled = const [];
  int pending = 0;
  bool loaded = false;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    await Roles.load();
    final t = await TemplateStore.list();
    final f = await FilledStore.list();
    final p = await FilledStore.pendingCount();
    if (!mounted) return;
    setState(() {
      templates = t;
      filled = f;
      pending = p;
      loaded = true;
    });
  }

  List<UploadedTemplate> get visible {
    final q = widget.query.trim().toLowerCase();
    return [
      for (final t in templates)
        if ((widget.group == null || t.group == widget.group) &&
            (q.isEmpty ||
                t.title.toLowerCase().contains(q) ||
                t.fields.any((f) => f.toLowerCase().contains(q))))
          t,
    ];
  }

  Future<void> upload() async {
    final item = await showUploadDialog(context);
    if (item == null || !mounted) return;
    await reload();
    if (mounted) message(context, 'Намунаи «${item.title}» илова шуд.');
  }

  Future<void> open(UploadedTemplate t, {FilledDoc? doc}) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => TplFillPage(template: t, filled: doc),
      ),
    );
    await reload();
  }

  Future<void> remove(UploadedTemplate t) async {
    if (!await confirm(
      context,
      'Нест кардани намуна',
      'Намунаи «${t.title}» барои ҳама нест карда мешавад.',
    )) {
      return;
    }
    await runAction(context, () => TemplateStore.remove(t.id));
    await reload();
  }

  Future<void> reopen(FilledDoc d) async {
    final t = templates.where((x) => x.id == d.templateId).firstOrNull;
    if (t == null) {
      message(context, 'Намунаи ин ҳуҷҷат нест карда шудааст.');
      return;
    }
    await open(t, doc: d);
  }

  @override
  Widget build(BuildContext context) {
    if (!loaded) return const SizedBox.shrink();
    final manager = Roles.canManageTemplates;
    final items = visible;
    final showFilled =
        filled.isNotEmpty &&
        widget.query.trim().isEmpty &&
        widget.group == null;
    if (items.isEmpty && !manager && !showFilled) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Row(
          children: [
            Icon(
              Icons.cloud_upload_outlined,
              size: 20,
              color: Tones.purple.fg(context),
            ),
            const SizedBox(width: 8),
            const Text(
              'Намунаҳои боршуда',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 8),
            Text(
              '${items.length}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            if (manager)
              FilledButton.icon(
                onPressed: upload,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Бор кардани намуна'),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Tones.purple.bg(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              manager
                  ? 'Ҳоло намунаи боршуда нест. «Бор кардани намуна»-ро пахш кунед ва файли Word ё Excel-ро бо ҷойҳои {{…}} интихоб кунед.'
                  : 'Намуна ёфт нашуд.',
              style: TextStyle(color: Tones.purple.fg(context)),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final columns = w >= 1100
                  ? 4
                  : w >= 760
                  ? 3
                  : w >= 480
                  ? 2
                  : 1;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 128,
                ),
                itemBuilder: (context, i) => _card(items[i], manager),
              );
            },
          ),
        if (showFilled) ...[
          const SizedBox(height: 20),
          Row(
            children: [
              Icon(
                Icons.task_alt_rounded,
                size: 20,
                color: Tones.teal.fg(context),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Ҳуҷҷатҳои пуркардаи ман',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              if (pending > 0)
                Tooltip(
                  message:
                      'Вақте ки пайваст ба маъмурият тайёр шавад, худкор фиристода мешаванд',
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Tones.amber.bg(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '⏳ $pending дар навбати фиристодан',
                      style: TextStyle(
                        color: Tones.amber.fg(context),
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (i, d) in filled.take(6).indexed) ...[
                  if (i > 0) const Divider(height: 1, indent: 64),
                  ListTile(
                    leading: Icon(
                      Icons.description_outlined,
                      color: Tones.teal.fg(context),
                    ),
                    title: Text(
                      d.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${_date(d.updated)}${d.edits > 0 ? ' · таҳрир: ${d.edits}' : ''}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => reopen(d),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _date(DateTime t) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}.${two(t.month)}.${t.year} ${two(t.hour)}:${two(t.minute)}';
  }

  Widget _card(UploadedTemplate t, bool manager) {
    final scheme = Theme.of(context).colorScheme;
    final excel = t.kind == TplKind.xlsx;
    final tone = excel ? Tones.teal : Tones.blue;
    final groupName = t.group >= 0 && t.group < sectionGroups.length
        ? sectionGroups[t.group].$1
        : 'Дигар';
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => open(t),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: tone.bg(context),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      excel
                          ? Icons.table_chart_rounded
                          : Icons.description_rounded,
                      color: tone.fg(context),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tone.bg(context),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      excel ? 'Excel' : 'Word',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: tone.fg(context),
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (manager)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Нест кардан',
                      onPressed: () => remove(t),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: Tones.red.fg(context),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                t.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$groupName · ${t.fields.isEmpty ? 'бе майдон' : '${t.fields.length} майдон'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
