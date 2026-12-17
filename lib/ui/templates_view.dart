// lib/ui/templates_view.dart
import 'package:flutter/material.dart';
import '../content/favorites.dart';
import '../content/section_groups.dart';
import '../content/template_catalog.dart';
import '../data.dart';
import '../richdoc/fillable_docs.dart';
import 'app_theme.dart';
import 'common.dart';
import 'doc_fill_page.dart';
import 'tpl/uploaded_section.dart';

/// Саҳифаи «Намунаҳо»: галереяи ҳуҷҷатҳои тайёр бо ҷустуҷӯ, гурӯҳҳо ва дӯстдошта.
/// Пахши корт намунаро фавран дар муҳаррир бо матни тайёр мекушояд.
class TemplatesView extends StatefulWidget {
  const TemplatesView({
    required this.sections,
    required this.onUse,
    required this.onOpenSection,
    super.key,
  });
  final List<Section> sections;

  /// Намунаро дар муҳаррир мекушояд (пас аз нигоҳдорӣ ба «Ҳуҷҷатҳои ман» меравад).
  final Future<void> Function(TemplateItem item) onUse;

  /// Барои асбобҳо (тестҳо, китобҳо, Python ...).
  final Future<void> Function(int id) onOpenSection;

  @override
  State<TemplatesView> createState() => _TemplatesViewState();
}

class _TemplatesViewState extends State<TemplatesView> {
  late final List<TemplateItem> all = buildTemplates(widget.sections);
  Favorites? favorites;
  String query = '';
  int? group; // null = «Ҳама»

  @override
  void initState() {
    super.initState();
    Favorites.load().then((f) {
      if (mounted) setState(() => favorites = f);
    });
  }

  bool isFavorite(TemplateItem item) => favorites?.contains(item.key) ?? false;

  Future<void> toggleFavorite(TemplateItem item) async {
    await favorites?.toggle(item.key);
    if (mounted) setState(() {});
  }

  List<TemplateItem> get visible => [
    for (final item in all)
      if ((group == null || groupOf(item.section.id) == group) &&
          item.matches(query))
        item,
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = visible;
    final favs = [
      for (final item in all)
        if (isFavorite(item)) item,
    ];
    final usedGroups = {for (final item in all) groupOf(item.section.id)};
    // Ҳангоми «Ҳама» ва бе ҷустуҷӯ намунаҳо зери сарлавҳаи гурӯҳ меоянд.
    final grouped = group == null && query.trim().isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Намунаҳо',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Намунаро интихоб кунед — он бо матни тайёр кушода мешавад',
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Tones.blue.bg(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${all.length} намуна',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Tones.blue.fg(context),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Ҷустуҷӯи намуна, масалан «фармон» ё «протокол»',
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Ҳама'),
              selected: group == null,
              onSelected: (_) => setState(() => group = null),
            ),
            for (final (i, g) in sectionGroups.indexed)
              if (usedGroups.contains(i))
                ChoiceChip(
                  label: Text(g.$1),
                  selected: group == i,
                  onSelected: (_) =>
                      setState(() => group = group == i ? null : i),
                ),
          ],
        ),
        // Намунаҳои Word/Excel, ки admin ё ёрдамчӣ бор кардаанд + ҳуҷҷатҳои пуркардаи ман.
        UploadedSection(query: query, group: group),
        if (grouped) ...[
          const SizedBox(height: 24),
          _heading(
            context,
            'Пур кардан дар барнома',
            fillableDocs.length,
            Icons.edit_document,
            Tones.red,
          ),
          _fillCards(context),
        ],
        if (favs.isNotEmpty && grouped) ...[
          const SizedBox(height: 24),
          _heading(
            context,
            'Дӯстдошта',
            favs.length,
            Icons.star_rounded,
            Tones.amber,
          ),
          _grid(favs),
        ],
        const SizedBox(height: 8),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              children: [
                Icon(
                  Icons.search_off_rounded,
                  size: 40,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Намуна ёфт нашуд',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Калимаи дигарро санҷед',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          )
        else if (grouped)
          for (final (i, g) in sectionGroups.indexed)
            ..._groupBlock(context, i, g, items)
        else ...[const SizedBox(height: 16), _grid(items)],
        const SizedBox(height: 28),
        _tools(context),
      ],
    );
  }

  /// Ҳуҷҷатҳое, ки дар барнома пур шуда, ба Word рангоранг мегузаранд.
  Widget _fillCards(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = box.maxWidth >= 760 ? 2 : 1;
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: fillableDocs.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 96,
        ),
        itemBuilder: (context, i) {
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
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(doc.icon, color: Colors.white, size: 28),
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
                          const SizedBox(height: 2),
                          Text(
                            doc.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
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
    },
  );

  /// Сарлавҳаи гурӯҳ ва кортҳои он (агар гурӯҳ холӣ бошад — ҳеҷ чиз).
  List<Widget> _groupBlock(
    BuildContext context,
    int index,
    (String, int, List<int>) g,
    List<TemplateItem> items,
  ) {
    final list = [
      for (final t in items)
        if (groupOf(t.section.id) == index) t,
    ];
    if (list.isEmpty) return const [];
    return [
      const SizedBox(height: 16),
      _heading(
        context,
        g.$1,
        list.length,
        Icons.folder_outlined,
        groupTones[g.$2],
      ),
      _grid(list),
    ];
  }

  Widget _heading(
    BuildContext context,
    String text,
    int count,
    IconData icon,
    Tone tone,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Icon(icon, size: 20, color: tone.fg(context)),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(width: 8),
        Text(
          '$count',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );

  Widget _grid(List<TemplateItem> items) => LayoutBuilder(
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
          mainAxisExtent: 148,
        ),
        itemBuilder: (context, i) => _card(context, items[i]),
      );
    },
  );

  /// Сатри аввали матни тайёр — то омӯзгор донад, ки дар дохил чӣ ҳаст.
  String _snippet(TemplateItem item) {
    for (final field in item.section.fields) {
      final text = (item.fields[field] ?? '').trim();
      if (text.isNotEmpty) return text.split('\n').first.replaceAll('___', '…');
    }
    return 'Майдонҳо: ${item.section.fields.take(3).join(', ')}';
  }

  Widget _card(BuildContext context, TemplateItem item) {
    final scheme = Theme.of(context).colorScheme;
    final tone = toneForSection(item.section.id);
    final fav = isFavorite(item);
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => widget.onUse(item),
        hoverColor: tone.bg(context).withValues(alpha: .45),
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
                      iconFor(item.section.id),
                      color: tone.fg(context),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (item.ready)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Tones.teal.bg(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Тайёр',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Tones.teal.fg(context),
                        ),
                      ),
                    ),
                  const Spacer(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: fav
                        ? 'Аз дӯстдошта хориҷ кардан'
                        : 'Ба дӯстдошта илова кардан',
                    onPressed: () => toggleFavorite(item),
                    icon: Icon(
                      fav ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: fav
                          ? Tones.amber.fg(context)
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  item.kind,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  item.section.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: tone.fg(context),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    _snippet(item),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Сатри асбобҳо дар поён: тестҳо, китобҳо, Python, тақвим ва ғайра.
  Widget _tools(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final byId = {for (final s in widget.sections) s.id: s};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        const SizedBox(height: 12),
        Text(
          'Асбобҳо',
          style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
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
                  label: Text(_shortTool(s)),
                  onPressed: () => widget.onOpenSection(id),
                ),
          ],
        ),
      ],
    );
  }

  String _shortTool(Section s) => switch (s.id) {
    33 => 'Тестҳо',
    25 => 'Китобҳо',
    34 => 'Python',
    12 => 'Тақвим',
    32 => 'Нақшаи синфхона',
    37 => 'Муҳаррири Word/Excel',
    _ => s.title,
  };
}
