// lib/ui/search_dialog.dart
import 'package:flutter/material.dart';
import '../content/section_groups.dart';
import '../data.dart';
import 'common.dart';

/// Натиҷаи ҷустуҷӯ: ё бахш, ё ҳуҷҷати корбар.
sealed class SearchHit {}

class SectionHit extends SearchHit {
  SectionHit(this.section);
  final Section section;
}

class RecordHit extends SearchHit {
  RecordHit(this.record);
  final Record record;
}

/// Ҷустуҷӯи умумӣ (Ctrl+K): дар ҳамаи 37 бахш ва ҳуҷҷатҳои ман.
Future<SearchHit?> showSearchDialog(
  BuildContext context, {
  required List<Section> sections,
  required List<Record> records,
}) => showDialog<SearchHit>(
  context: context,
  builder: (_) => _SearchDialog(sections: sections, records: records),
);

class _SearchDialog extends StatefulWidget {
  const _SearchDialog({required this.sections, required this.records});
  final List<Section> sections;
  final List<Record> records;
  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  String query = '';

  List<SearchHit> get hits {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return [for (final s in widget.sections) SectionHit(s)];
    }
    bool has(String text) => text.toLowerCase().contains(q);
    return [
      for (final s in widget.sections)
        if (s.id.toString() == q || has(s.title) || s.kinds.any(has))
          SectionHit(s),
      for (final r in widget.records)
        if (has(r.title) || has(r.kind)) RecordHit(r),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = hits;
    final byId = {for (final s in widget.sections) s.id: s};
    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.fromLTRB(16, 60, 16, 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                autofocus: true,
                onChanged: (v) => setState(() => query = v),
                onSubmitted: (_) {
                  if (items.isNotEmpty) Navigator.pop(context, items.first);
                },
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search_rounded),
                  hintText: 'Бахш, намуна ё ҳуҷҷат, масалан «фармон» ё «9»',
                ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        'Чизе ёфт нашуд. Калимаи дигарро санҷед.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, i) => switch (items[i]) {
                        SectionHit(:final section) => _tile(
                          context,
                          id: section.id,
                          title: '${section.id}. ${section.title}',
                          subtitle: section.kinds.join(' · '),
                          trailing: 'Бахш',
                          hit: items[i],
                        ),
                        RecordHit(:final record) => _tile(
                          context,
                          id: record.section,
                          title: record.title,
                          subtitle: byId[record.section]?.title ?? record.kind,
                          trailing: 'Ҳуҷҷат',
                          hit: items[i],
                        ),
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Text(
                    'Enter — кушодан · Esc — пӯшидан',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${items.length} натиҷа',
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required int id,
    required String title,
    required String subtitle,
    required String trailing,
    required SearchHit hit,
  }) {
    final tone = toneForSection(id);
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: tone.bg(context),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(iconFor(id), color: tone.fg(context), size: 20),
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Text(
        trailing,
        style: TextStyle(
          fontSize: 12,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      onTap: () => Navigator.pop(context, hit),
    );
  }
}
