// lib/namuna/namuna_cards.dart
import 'package:flutter/material.dart';
import '../content/section_groups.dart';
import '../ui/app_theme.dart';
import 'namuna_models.dart';

/// Иконкаи категория аз рӯи номи кӯтоҳ (дар база: icon).
IconData categoryIcon(String icon) => switch (icon) {
  'plan' => Icons.event_note_rounded,
  'report' => Icons.bar_chart_rounded,
  'official' => Icons.gavel_rounded,
  'school' => Icons.school_rounded,
  'room' => Icons.computer_rounded,
  'calendar' => Icons.calendar_month_rounded,
  _ => Icons.folder_rounded,
};

Tone categoryTone(int color) => groupTones[color.abs() % groupTones.length];

String shortDate(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  final now = DateTime.now();
  if (t.year == now.year && t.month == now.month && t.day == now.day) {
    return 'имрӯз ${two(t.hour)}:${two(t.minute)}';
  }
  return '${two(t.day)}.${two(t.month)}.${t.year}';
}

/// Нишонаи хурди ранга (Word, НАВ, ҳолат ва ғ.).
class NamunaBadge extends StatelessWidget {
  const NamunaBadge(this.text, this.tone, {super.key});
  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: tone.bg(context),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: tone.fg(context),
      ),
    ),
  );
}

/// Корти намунаи админ.
class TemplateCard extends StatelessWidget {
  const TemplateCard({
    required this.template,
    required this.subtitle,
    required this.onTap,
    this.onDelete,
    super.key,
  });
  final DocTemplate template;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final t = template;
    final excel = t.kind.isExcel;
    final tone = t.kind.isPdf
        ? Tones.red
        : excel
        ? Tones.teal
        : Tones.blue;
    final due = t.dueDate;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: tone.bg(context),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      t.kind.isPdf
                          ? Icons.picture_as_pdf_rounded
                          : excel
                          ? Icons.table_chart_rounded
                          : Icons.description_rounded,
                      color: tone.fg(context),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 8),
                  NamunaBadge(t.kind.label, tone),
                  if (t.isNew) ...[
                    const SizedBox(width: 6),
                    const NamunaBadge('НАВ', Tones.red),
                  ],
                  if (!t.published) ...[
                    const SizedBox(width: 6),
                    const NamunaBadge('Пинҳон', Tones.amber),
                  ],
                  const Spacer(),
                  if (onDelete != null)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Нест кардан',
                      onPressed: onDelete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: Tones.red.fg(context),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  t.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                due == null
                    ? subtitle
                    : '$subtitle · то ${shortDate(due)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: due == null
                      ? scheme.onSurfaceVariant
                      : Tones.red.fg(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Сатри ҳуҷҷати омӯзгор дар «Ҳуҷҷатҳои ман».
class MyDocTile extends StatelessWidget {
  const MyDocTile({
    required this.doc,
    required this.onOpen,
    required this.onReplace,
    required this.onDelete,
    super.key,
  });
  final UserDoc doc;
  final VoidCallback onOpen, onReplace, onDelete;

  @override
  Widget build(BuildContext context) {
    final seen = doc.status == DocStatus.seen;
    final parts = [
      if (doc.categoryTitle.isNotEmpty) doc.categoryTitle,
      'в${doc.version}',
      shortDate(doc.updatedAt),
    ];
    return ListTile(
      onTap: onOpen,
      leading: Icon(
        doc.kind.isExcel
            ? Icons.table_chart_outlined
            : Icons.description_outlined,
        color: Tones.teal.fg(context),
      ),
      title: Text(
        doc.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(parts.join(' · ')),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          NamunaBadge(doc.status.label, seen ? Tones.teal : Tones.blue),
          PopupMenuButton<int>(
            tooltip: 'Амалҳо',
            onSelected: (v) {
              if (v == 0) {
                onOpen();
              } else if (v == 1) {
                onReplace();
              } else {
                onDelete();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 0, child: Text('Кушодан дар Word/WPS')),
              PopupMenuItem(value: 1, child: Text('Фиристодани файли тайёр')),
              PopupMenuItem(value: 2, child: Text('Нест кардан')),
            ],
          ),
        ],
      ),
    );
  }
}
