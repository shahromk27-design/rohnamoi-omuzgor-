// lib/namuna/admin/admin_docs_tab.dart
import 'package:flutter/material.dart';
import '../../ui/app_theme.dart';
import '../../ui/common.dart';
import '../namuna_cards.dart';
import '../namuna_models.dart';
import '../namuna_repo.dart';
import 'admin_repo.dart';

/// Ҷадвали «Ҳуҷҷатҳо»: ҳамаи ҳуҷҷатҳое, ки омӯзгорон фиристодаанд.
class AdminDocsTab extends StatefulWidget {
  const AdminDocsTab({required this.docs, super.key});
  final List<UserDoc> docs;

  @override
  State<AdminDocsTab> createState() => _AdminDocsTabState();
}

class _AdminDocsTabState extends State<AdminDocsTab> {
  /// null — ҳама; sent — навҳо; seen — дидашуда.
  DocStatus? status = DocStatus.sent;
  String query = '';

  List<UserDoc> get visible {
    final q = query.trim().toLowerCase();
    return [
      for (final d in widget.docs)
        if ((status == null || d.status == status) &&
            (q.isEmpty ||
                d.ownerName.toLowerCase().contains(q) ||
                d.ownerSchool.toLowerCase().contains(q) ||
                d.title.toLowerCase().contains(q)))
          d,
    ];
  }

  Future<void> open(UserDoc d) =>
      runAction(context, () => AdminRepo.openForReview(d));

  @override
  Widget build(BuildContext context) {
    final list = visible;
    final fresh = widget.docs.where((d) => d.status == DocStatus.sent).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Ҷустуҷӯ: ному насаб, мактаб ё ҳуҷҷат',
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: Text('Нав $fresh'),
              selected: status == DocStatus.sent,
              onSelected: (_) => setState(() => status = DocStatus.sent),
            ),
            ChoiceChip(
              label: const Text('Дида шуд'),
              selected: status == DocStatus.seen,
              onSelected: (_) => setState(() => status = DocStatus.seen),
            ),
            ChoiceChip(
              label: Text('Ҳама ${widget.docs.length}'),
              selected: status == null,
              onSelected: (_) => setState(() => status = null),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Ҳуҷҷат нест.', textAlign: TextAlign.center),
          ),
        for (final d in list) _row(context, d),
      ],
    );
  }

  Widget _row(BuildContext context, UserDoc d) {
    final seen = d.status == DocStatus.seen;
    final name = d.ownerName.isEmpty ? 'Бе ном' : d.ownerName;
    final info = [
      if (d.ownerSchool.isNotEmpty) d.ownerSchool,
      if (d.categoryTitle.isNotEmpty) d.categoryTitle,
      'в${d.version}',
      shortDate(d.updatedAt),
    ];
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => open(d),
        leading: CircleAvatar(
          backgroundColor: (seen ? Tones.teal : Tones.blue).bg(context),
          child: Text(
            name.characters.first.toUpperCase(),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: (seen ? Tones.teal : Tones.blue).fg(context),
            ),
          ),
        ),
        title: Text(
          '$name — ${d.title}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(info.join(' · ')),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            NamunaBadge(d.status.label, seen ? Tones.teal : Tones.blue),
            PopupMenuButton<int>(
              tooltip: 'Амалҳо',
              onSelected: (v) {
                if (v == 0) {
                  open(d);
                } else if (v == 1) {
                  runAction(context, () => AdminRepo.download(d));
                } else {
                  runAction(context, () => NamunaRepo.markSeen(d));
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 0, child: Text('Кушодан дар Word/WPS')),
                const PopupMenuItem(value: 1, child: Text('Боргирӣ')),
                if (!seen)
                  const PopupMenuItem(value: 2, child: Text('«Дида шуд»')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
