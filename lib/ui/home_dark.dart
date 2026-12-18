// lib/ui/home_dark.dart
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../books/study_books.dart';
import '../content/holidays.dart';
import '../data.dart';
import 'calendar_panel.dart' show recordDays;
import 'common.dart';
import 'fx/fx_background.dart';
import 'fx/fx_colors.dart';
import 'fx/fx_glass.dart';
import 'fx/fx_nav.dart';
import 'fx/fx_text.dart';
import 'home_dark_parts.dart';
import 'news_card.dart' show agoText;

/// Номи барнома дар кунҷи чапи боло.
const homeBrand = 'Роҳнамои омӯзгор';

const _days = [
  'Душанбе',
  'Сешанбе',
  'Чоршанбе',
  'Панҷшанбе',
  'Ҷумъа',
  'Шанбе',
  'Якшанбе',
];

/// Саҳифаи асосии «Роҳнамои омӯзгор»: Liquid Glass, заминаи зинда, микросхемаи аниматсионӣ,
/// ҳисобкунакҳо ва менюи поёни шинокунанда.
/// Ин саҳифа заминаи худ ва менюи худро дорад (дар dashboard.dart барои page == 0).
class HomeDark extends StatelessWidget {
  const HomeDark({
    required this.store,
    required this.userName,
    required this.page,
    required this.onSelectPage,
    required this.onOpenSection,
    required this.onEditRecord,
    required this.onReports,
    required this.onOpenAi,
    required this.onNewLesson,
    required this.onSearch,
    required this.onTheme,
    required this.onOpenMtitr,
    required this.onOpenTests,
    required this.onOpenPython,
    required this.onOpenBook,
    required this.onOpenNews,
    this.newsCount = 0,
    this.newsUnread = 0,
    this.photo,
    super.key,
  });
  final Workspace store;
  final String userName;
  final int page;
  final ValueChanged<int> onSelectPage;
  final Future<void> Function(int id) onOpenSection;
  final void Function(Record record) onEditRecord;
  final VoidCallback onReports, onOpenAi, onNewLesson, onSearch, onTheme;

  /// «Амалҳои зуд»: МТИТР AI, тестҳои ТИ, Python ва китобҳои омӯзишӣ.
  final VoidCallback onOpenMtitr, onOpenTests, onOpenPython;
  final void Function(StudyBook book) onOpenBook;

  /// «Хабарҳо» — эълонҳои маъмурият (канали «Эълонҳои мактаб»).
  final VoidCallback onOpenNews;
  final int newsCount, newsUnread;

  /// Акси профил (аз «Профил»), агар бошад.
  final Uint8List? photo;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 1000;
    return Material(
      color: Fx.deepSpace,
      child: FxBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        wide ? 32 : 16,
                        16,
                        wide ? 32 : 16,
                        24,
                      ),
                      children: [
                        _topBar(wide),
                        const SizedBox(height: 18),
                        _greeting(wide),
                        const SizedBox(height: 18),
                        if (wide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 13,
                                child: _Appear(
                                  delay: 0,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: _left(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                flex: 8,
                                child: _Appear(
                                  delay: 150,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: _right(),
                                  ),
                                ),
                              ),
                            ],
                          )
                        else
                          _Appear(
                            delay: 0,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ..._left(),
                                const SizedBox(height: 16),
                                ..._right(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              FxNavBar(index: page, onSelect: onSelectPage),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Боло ----------

  Widget _topBar(bool wide) {
    final initial = userName.trim().isEmpty
        ? ''
        : userName.trim().characters.first.toUpperCase();
    return Row(
      children: [
        const Flexible(child: FxLogo(homeBrand)),
        const Spacer(),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onSearch,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                const Icon(Icons.search_rounded, color: Dark.cyan, size: 20),
                if (wide) ...[
                  const SizedBox(width: 8),
                  const Text(
                    'Ҷустуҷӯ дар ҳамаи бахшҳо',
                    style: TextStyle(color: Dark.cyan),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: Dark.cyan.withValues(alpha: .5),
                      ),
                    ),
                    child: const Text(
                      'Ctrl+K',
                      style: TextStyle(
                        color: Dark.cyan,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: 'Иваз кардани мавзӯъ',
          onPressed: onTheme,
          icon: const Icon(Icons.light_mode_outlined, color: Dark.text),
        ),
        FxBell(active: newsUnread > 0, onTap: onOpenNews),
        const SizedBox(width: 4),
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => onSelectPage(4),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(colors: [Fx.sapphire, Fx.cyan]),
              border: Border.all(color: Colors.white.withValues(alpha: .6)),
            ),
            child: ClipOval(
              child: photo != null
                  ? Image.memory(
                      photo!,
                      fit: BoxFit.cover,
                      width: 38,
                      height: 38,
                    )
                  : Center(
                      child: initial.isEmpty
                          ? const Icon(
                              Icons.person_rounded,
                              color: Colors.white,
                              size: 22,
                            )
                          : Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _greeting(bool wide) {
    final now = DateTime.now();
    final hour = now.hour;
    // Саломи вобаста ба вақти рӯз.
    final part = hour < 5
        ? 'Шаби хуш'
        : hour < 11
        ? 'Субҳ ба хайр'
        : hour < 17
        ? 'Рӯз ба хайр'
        : 'Шом ба хайр';
    final who = userName.isEmpty ? 'омӯзгори муҳтарам' : userName;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FxClockPill(
          dateText:
              '${_days[now.weekday - 1]}, ${now.day} ${monthNames[now.month - 1].toLowerCase()}и соли ${now.year}',
        ),
        const SizedBox(height: 12),
        FxTypewriter(
          'Ассалому алайкум, $who!',
          style: TextStyle(
            fontSize: wide ? 34 : 25,
            fontWeight: FontWeight.w900,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$part! Маорифи рақамӣ — ояндаи дурахшон.',
          style: const TextStyle(
            color: Dark.muted,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // ---------- Сутуни чап ----------

  List<Widget> _left() {
    final docs = store.records
        .where((r) => r.section != 29 && r.section != 33)
        .length;
    final tests = store.records.where((r) => r.section == 33).length;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final events = store.records
        .where(
          (r) =>
              r.section == 12 && recordDays(r).any((d) => !d.isBefore(start)),
        )
        .length;

    final stats = [
      DarkStat(
        icon: Icons.folder_outlined,
        color: Dark.sky,
        value: docs,
        label: 'Ҳуҷҷатҳои ман',
      ),
      DarkStat(
        icon: Icons.campaign_outlined,
        color: Dark.teal,
        value: newsCount,
        label: newsUnread > 0 ? 'Хабарҳо · $newsUnread нав' : 'Хабарҳо',
        onTap: onOpenNews,
      ),
      DarkStat(
        icon: Icons.event_outlined,
        color: Dark.amber,
        value: events,
        label: 'Чорабиниҳои оянда',
        onTap: () => onOpenSection(12),
      ),
      DarkStat(
        icon: Icons.fact_check_outlined,
        color: Dark.purple,
        value: tests,
        label: 'Тестҳои гузашта',
        onTap: () => onOpenSection(33),
      ),
    ];
    final actions = [
      DarkAction(
        icon: Icons.folder_copy_outlined,
        color: Dark.amber,
        title: 'Ҳуҷҷатҳои муфид',
        subtitle: 'Намунаҳо ва китобҳо',
        onTap: () => onSelectPage(1),
      ),
      DarkAction(
        icon: Icons.auto_awesome,
        color: Dark.purple,
        title: 'МТИТР AI',
        subtitle: 'Ёрдамчии зеҳни сунъӣ',
        onTap: onOpenMtitr,
      ),
      DarkAction(
        icon: Icons.quiz_outlined,
        color: Dark.teal,
        title: 'Тестҳо',
        subtitle: 'ТИ · 5–11 · 25 савол',
        onTap: onOpenTests,
      ),
      DarkAction(
        icon: Icons.code_rounded,
        color: Dark.sky,
        title: 'Python',
        subtitle: 'Омӯзиш аз сифр',
        onTap: onOpenPython,
      ),
      DarkAction(
        icon: Icons.translate_rounded,
        color: Dark.pink,
        title: 'Забони русӣ',
        subtitle: 'Аз сифр · PDF',
        onTap: () => onOpenBook(StudyBook.russian),
      ),
      DarkAction(
        icon: Icons.language_rounded,
        color: Dark.sky,
        title: 'Забони англисӣ',
        subtitle: 'Аз сифр · PDF',
        onTap: () => onOpenBook(StudyBook.english),
      ),
      DarkAction(
        icon: Icons.g_translate_rounded,
        color: Dark.amber,
        title: 'Забони чинӣ',
        subtitle: 'Аз сифр · PDF',
        onTap: () => onOpenBook(StudyBook.chinese),
      ),
      DarkAction(
        icon: Icons.psychology_rounded,
        color: Dark.purple,
        title: 'Зеҳни сунъӣ',
        subtitle: 'Аз сифр · PDF',
        onTap: () => onOpenBook(StudyBook.ai),
      ),
    ];

    return [
      DarkHero(onTemplates: () => onSelectPage(1), onNewLesson: onNewLesson),
      const SizedBox(height: 14),
      _grid(stats, extent: 72, wideColumns: 4),
      const SizedBox(height: 18),
      const DarkHeading('Амалҳои зуд'),
      _grid(actions, extent: 112, wideColumns: 4),
    ];
  }

  Widget _grid(
    List<Widget> items, {
    required double extent,
    required int wideColumns,
  }) => LayoutBuilder(
    builder: (context, box) => GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: box.maxWidth >= 600 ? wideColumns : 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: extent,
      ),
      children: items,
    ),
  );

  // ---------- Сутуни рост ----------

  List<Widget> _right() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);

    // Чорабинии наздиктарин аз бахши 12.
    (DateTime, Record)? event;
    for (final r in store.records.where((r) => r.section == 12)) {
      for (final d in recordDays(r)) {
        if (!d.isBefore(start) && (event == null || d.isBefore(event.$1))) {
          event = (d, r);
        }
      }
    }
    String when(DateTime d) {
      final days = d.difference(start).inDays;
      return days == 0
          ? 'Имрӯз'
          : days == 1
          ? 'Фардо'
          : '$days рӯз';
    }

    // Се иди навбатӣ.
    final holidays = <(DateTime, Holiday)>[];
    final seen = <String>{};
    for (var i = 0; i < 400 && holidays.length < 3; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      for (final h in holidaysOn(d)) {
        if (seen.add(h.name) && holidays.length < 3) holidays.add((d, h));
      }
    }

    final recent =
        store.records.where((r) => r.section != 29 && r.section != 33).toList()
          ..sort((a, b) => b.updated.compareTo(a.updated));

    return [
      DarkHeading('Имрӯз', onAll: () => onOpenSection(12)),
      DarkTile(
        icon: Icons.add_box_outlined,
        color: Dark.teal,
        title: event == null ? 'Чорабинӣ нест' : event.$2.title,
        subtitle: event == null ? 'Барои илова пахш кунед' : when(event.$1),
        onTap: () => onOpenSection(12),
      ),
      const SizedBox(height: 6),
      const DarkHeading('Ҳуҷҷатҳои охирин'),
      if (recent.isEmpty)
        DarkTile(
          icon: Icons.description_outlined,
          color: Dark.sky,
          title: 'Ҳуҷҷати аввалин',
          subtitle: 'Аз намуна оғоз кунед',
          onTap: () => onSelectPage(1),
        )
      else
        for (final r in recent.take(3))
          DarkTile(
            icon: iconFor(r.section),
            color: Dark.sky,
            title: r.title,
            subtitle: '${r.kind} · ${agoText(r.updated)}',
            onTap: () => onEditRecord(r),
          ),
      const SizedBox(height: 6),
      DarkHeading('Идҳои оянда', onAll: () => onOpenSection(12)),
      for (final (day, h) in holidays)
        DarkTile(
          icon: Icons.celebration_outlined,
          color: Dark.amber,
          title: h.name,
          subtitle:
              '${day.day} ${monthNames[day.month - 1].toLowerCase()} ${day.year} · ${when(day)}${h.approximate ? ' · тахминӣ' : ''}',
          onTap: () => onOpenSection(12),
        ),
    ];
  }
}

/// Пайдошавии нарм: аз поён каме боло мебарояд ва равшан мешавад.
class _Appear extends StatelessWidget {
  const _Appear({required this.child, required this.delay});
  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 650 + delay),
      curve: Interval(delay / (650 + delay), 1, curve: Curves.easeOutCubic),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 24),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
