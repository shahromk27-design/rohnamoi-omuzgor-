// lib/namuna/namuna_parts.dart
import 'package:flutter/material.dart';
import '../content/template_catalog.dart';
import '../data.dart';
import '../richdoc/fillable_docs.dart';
import '../ui/app_theme.dart';
import '../ui/common.dart';
import '../ui/doc_fill_page.dart';

/// Сарлавҳаи қисм: иконка, ном, шумора ва тугмаҳои иловагӣ дар рост.
class NamunaHeading extends StatelessWidget {
  const NamunaHeading({
    required this.text,
    required this.icon,
    required this.tone,
    this.count,
    this.trailing = const [],
    super.key,
  });
  final String text;
  final IconData icon;
  final Tone tone;
  final int? count;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 20, color: tone.fg(context)),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        if (count != null) ...[
          const SizedBox(width: 8),
          Text(
            '$count',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const Spacer(),
        ...trailing,
      ],
    ),
  );
}

/// Се рақами кӯтоҳ дар боло.
class NamunaStats extends StatelessWidget {
  const NamunaStats({
    required this.total,
    required this.fresh,
    required this.mine,
    super.key,
  });
  final int total, fresh, mine;

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, int value, Tone tone) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: tone.bg(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 12, color: tone.fg(context)),
            ),
            Text(
              '$value',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: tone.fg(context),
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        tile('Намунаҳо', total, Tones.blue),
        const SizedBox(width: 10),
        tile('Нав дар ин ҳафта', fresh, Tones.red),
        const SizedBox(width: 10),
        tile('Ҳуҷҷатҳои ман', mine, Tones.teal),
      ],
    );
  }
}

/// Шабакаи кортҳо (шумораи сутунҳо аз рӯи васеъӣ).
Widget namunaGrid({
  required int count,
  required double height,
  required Widget Function(BuildContext, int) builder,
  int maxColumns = 4,
}) => LayoutBuilder(
  builder: (context, box) {
    final w = box.maxWidth;
    final columns = w >= 1100
        ? maxColumns
        : w >= 760
        ? (maxColumns < 3 ? maxColumns : 3)
        : w >= 480
        ? 2
        : 1;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: height,
      ),
      itemBuilder: builder,
    );
  },
);

/// «Пур кардан дар барнома»: Ифтихорнома, Маълумотнома ва ғ.
class FillDocCards extends StatelessWidget {
  const FillDocCards({super.key});

  @override
  Widget build(BuildContext context) => namunaGrid(
    count: fillableDocs.length,
    height: 88,
    maxColumns: 2,
    builder: (context, i) {
      final doc = fillableDocs[i];
      final color = Color(0xFF000000 | doc.color);
      return Material(
        color: color.withValues(alpha: .08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: color.withValues(alpha: .35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push<void>(
            context,
            MaterialPageRoute(builder: (_) => DocFillPage(doc: doc)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(doc.icon, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        doc.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.edit_rounded, color: color),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Сатри «Асбобҳо» дар поён: тестҳо, китобҳо, Python ва ғ.
class NamunaTools extends StatelessWidget {
  const NamunaTools({required this.sections, required this.onOpen, super.key});
  final List<Section> sections;
  final Future<void> Function(int id) onOpen;

  static String _short(Section s) => switch (s.id) {
    33 => 'Тестҳо',
    25 => 'Китобҳо',
    34 => 'Python',
    12 => 'Тақвим',
    32 => 'Нақшаи синфхона',
    37 => 'Муҳаррири Word/Excel',
    _ => s.title,
  };

  @override
  Widget build(BuildContext context) {
    final byId = {for (final s in sections) s.id: s};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        const Divider(),
        const SizedBox(height: 12),
        Text(
          'Асбобҳо',
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final id in toolSectionIds)
              if (byId[id] case final s?)
                ActionChip(
                  avatar: Icon(iconFor(id), size: 18),
                  label: Text(_short(s)),
                  onPressed: () => onOpen(id),
                ),
          ],
        ),
      ],
    );
  }
}
