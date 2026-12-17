// lib/ui/home_view.dart
import 'package:flutter/material.dart';
import '../content/holidays.dart';
import '../data.dart';
import 'app_theme.dart';
import 'calendar_panel.dart' show recordDays;
import 'common.dart';
import 'home_parts.dart';
import 'news_card.dart';

/// Саҳифаи асосӣ: хабарҳои фаврӣ, рақамҳо, амалҳои зуд, хабарҳо,
/// имрӯз, ҳуҷҷатҳои охирин ва идҳои оянда.
class HomeView extends StatelessWidget {
  const HomeView({
    required this.store,
    required this.sections,
    required this.onOpenSection,
    required this.onSearch,
    required this.onEditRecord,
    required this.onReports,
    required this.onOpenAi,
    required this.onGoto,
    required this.onNewLesson,
    this.userName = '',
    super.key,
  });
  final Workspace store;
  final List<Section> sections;
  final Future<void> Function(int id) onOpenSection;
  final VoidCallback onSearch;
  final void Function(Record record) onEditRecord;
  final VoidCallback onReports;
  final VoidCallback onOpenAi;
  final void Function(int page) onGoto;
  final VoidCallback onNewLesson;
  final String userName;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    final news = store.records.where((r) => r.section == 29).toList()
      ..sort((a, b) => b.updated.compareTo(a.updated));
    final urgent = news.where(isUrgent).take(5).toList();
    final regular = news.where((r) => !isUrgent(r)).take(3).toList();
    final docs = store.records
        .where((r) => r.section != 29 && r.section != 33)
        .toList();

    final left = <Widget>[
      if (urgent.isNotEmpty)
        UrgentCarousel(items: urgent, onOpen: onEditRecord)
      else
        WelcomeBanner(onTemplates: () => onGoto(1), onNewLesson: onNewLesson),
      const SizedBox(height: 16),
      stats(context, docs.length, news.length),
      const SizedBox(height: 24),
      const SectionTitle('Амалҳои зуд'),
      actions(),
      if (regular.isNotEmpty) ...[
        const SizedBox(height: 24),
        SectionTitle('Хабарҳо', action: () => onOpenSection(29)),
        for (final item in regular) NewsTile(item, onOpen: onEditRecord),
      ],
    ];
    final right = <Widget>[
      SectionTitle(
        'Имрӯз',
        action: () => onOpenSection(12),
        actionLabel: 'Тақвим',
      ),
      today(context),
      const SizedBox(height: 24),
      SectionTitle('Ҳуҷҷатҳои охирин (${docs.length})'),
      recentList(context, docs.take(5).toList()),
      const SizedBox(height: 24),
      SectionTitle(
        'Идҳои оянда',
        action: () => onOpenSection(12),
        actionLabel: 'Тақвим',
      ),
      holidaysCard(context),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header(context, news.length, wide),
        const SizedBox(height: 20),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 13,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: left,
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: right,
                ),
              ),
            ],
          )
        else ...[
          ...left,
          const SizedBox(height: 24),
          ...right,
        ],
        const SizedBox(height: 12),
      ],
    );
  }

  Widget header(BuildContext context, int newsCount, bool wide) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final date =
        '${dayFull[now.weekday - 1]}, ${now.day} ${monthNames[now.month - 1].toLowerCase()} ${now.year}';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                date,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(
                userName.isEmpty
                    ? 'Ассалому алейкум!'
                    : 'Ассалому алейкум, $userName!',
                style: TextStyle(
                  fontSize: wide ? 26 : 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        if (wide) ...[
          SizedBox(
            width: 320,
            child: Material(
              color: scheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: scheme.outlineVariant),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onSearch,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Ҷустуҷӯ дар ҳамаи бахшҳо',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: scheme.outlineVariant),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Ctrl+K',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ] else ...[
          IconButton.filledTonal(
            tooltip: 'Ҷустуҷӯ',
            iconSize: 24,
            onPressed: onSearch,
            icon: const Icon(Icons.search_rounded),
          ),
          const SizedBox(width: 8),
        ],
        IconButton.filledTonal(
          tooltip: 'Хабарҳо',
          iconSize: 24,
          onPressed: () => onOpenSection(29),
          icon: Badge(
            isLabelVisible: newsCount > 0,
            smallSize: 9,
            child: const Icon(Icons.notifications_none_rounded),
          ),
        ),
      ],
    );
  }

  Widget stats(BuildContext context, int docs, int news) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    var events = 0;
    for (final r in store.records.where((r) => r.section == 12)) {
      if (recordDays(r).any((d) => !d.isBefore(start))) events++;
    }
    final tests = store.records.where((r) => r.section == 33).length;
    final cards = [
      StatCard(
        icon: Icons.folder_outlined,
        label: 'Ҳуҷҷатҳои ман',
        value: '$docs',
        tone: Tones.blue,
      ),
      StatCard(
        icon: Icons.campaign_outlined,
        label: 'Хабарҳо',
        value: '$news',
        tone: Tones.red,
        onTap: () => onOpenSection(29),
      ),
      StatCard(
        icon: Icons.event_outlined,
        label: 'Чорабиниҳои оянда',
        value: '$events',
        tone: Tones.teal,
        onTap: () => onOpenSection(12),
      ),
      StatCard(
        icon: Icons.quiz_outlined,
        label: 'Тестҳои гузашта',
        value: '$tests',
        tone: Tones.purple,
        onTap: () => onOpenSection(33),
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) => GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: box.maxWidth >= 560 ? 4 : 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          mainAxisExtent: 84,
        ),
        children: cards,
      ),
    );
  }

  Widget actions() {
    final items = <(IconData, String, String, Tone, VoidCallback)>[
      (
        Icons.description_outlined,
        'Конспект',
        'Нақшаи дарс',
        Tones.blue,
        () => onOpenSection(7),
      ),
      (
        Icons.bar_chart_rounded,
        'Ҳисобот',
        'Семоҳа, солона',
        Tones.teal,
        onReports,
      ),
      (
        Icons.assignment_outlined,
        'Ҳуҷҷатҳо',
        'Фармон, мактуб',
        Tones.amber,
        () => onOpenSection(8),
      ),
      (
        Icons.quiz_outlined,
        'Тестҳо',
        '9 фан, 5–11',
        Tones.purple,
        () => onOpenSection(33),
      ),
      (
        Icons.calendar_month_outlined,
        'Тақвим',
        'Идҳо, чорабиниҳо',
        Tones.red,
        () => onOpenSection(12),
      ),
      (
        Icons.menu_book_rounded,
        'Китобхона',
        'Синфҳои 1–11',
        Tones.teal,
        () => onOpenSection(25),
      ),
      (
        Icons.code_rounded,
        'Python',
        '16 дарс',
        Tones.blue,
        () => onOpenSection(34),
      ),
      (Icons.auto_awesome, 'Ёвари AI', 'Пешнавис', Tones.purple, onOpenAi),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth >= 700
            ? 4
            : box.maxWidth >= 420
            ? 3
            : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 84,
          ),
          itemBuilder: (context, i) {
            final (icon, title, subtitle, tone, tap) = items[i];
            return ActionCard(
              icon: icon,
              title: title,
              subtitle: subtitle,
              tone: tone,
              onTap: tap,
            );
          },
        );
      },
    );
  }

  Widget today(BuildContext context) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    (DateTime, Record)? event;
    for (final r in store.records.where((r) => r.section == 12)) {
      for (final d in recordDays(r)) {
        if (!d.isBefore(start) && (event == null || d.isBefore(event.$1))) {
          event = (d, r);
        }
      }
    }
    (DateTime, Holiday)? holiday;
    for (var i = 0; i < 400 && holiday == null; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      for (final h in holidaysOn(d)) {
        if (h.dayOff) {
          holiday = (d, h);
          break;
        }
      }
    }
    String when(DateTime d) {
      final days = d.difference(start).inDays;
      return days == 0
          ? 'Имрӯз'
          : days == 1
          ? 'Фардо'
          : '$days рӯз монд';
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          _todayRow(
            context,
            Tones.blue,
            Icons.event_note_outlined,
            event == null ? 'Чорабинӣ нест' : event.$2.title,
            event == null ? 'Барои илова пахш кунед' : when(event.$1),
          ),
          const Divider(height: 1, indent: 64),
          _todayRow(
            context,
            Tones.red,
            Icons.celebration_outlined,
            holiday == null ? 'Иди наздик' : holiday.$2.name,
            holiday == null
                ? '—'
                : '${when(holiday.$1)} · ${holiday.$1.day} ${monthNames[holiday.$1.month - 1].toLowerCase()}',
          ),
        ],
      ),
    );
  }

  Widget _todayRow(
    BuildContext context,
    Tone tone,
    IconData icon,
    String title,
    String subtitle,
  ) => ListTile(
    onTap: () => onOpenSection(12),
    leading: Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: tone.bg(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: tone.fg(context), size: 21),
    ),
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontWeight: FontWeight.w700),
    ),
    subtitle: Text(subtitle),
  );

  /// Се иди навбатӣ (пас аз иди наздике, ки дар «Имрӯз» нишон дода шуд).
  Widget holidaysCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final found = <(DateTime, Holiday)>[];
    final seen = <String>{};
    for (var i = 0; i < 400 && found.length < 4; i++) {
      final d = DateTime(start.year, start.month, start.day + i);
      for (final h in holidaysOn(d)) {
        if (seen.add(h.name)) found.add((d, h));
      }
    }
    // Иди аввал аллакай дар корти «Имрӯз» ҳаст.
    final items = found.skip(1).toList();
    if (items.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Иди дигар ёфт нашуд.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, (day, h)) in items.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 64),
            ListTile(
              onTap: () => onOpenSection(12),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Tones.red.bg(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${day.day}',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        height: 1,
                        color: Tones.red.fg(context),
                      ),
                    ),
                    Text(
                      monthNames[day.month - 1].substring(0, 3).toLowerCase(),
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.2,
                        color: Tones.red.fg(context),
                      ),
                    ),
                  ],
                ),
              ),
              title: Text(
                h.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                [
                  '${day.difference(start).inDays} рӯз монд',
                  if (h.dayOff) 'рӯзи истироҳат',
                  if (h.approximate) 'тахминӣ',
                ].join(' · '),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget recentList(BuildContext context, List<Record> recent) {
    final scheme = Theme.of(context).colorScheme;
    if (recent.isEmpty) {
      return Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 26, horizontal: 16),
          child: Column(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                size: 36,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              const Text(
                'Ҳоло ҳуҷҷат нест',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Аз «Намунаҳо» аввалин ҳуҷҷатро созед.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, r) in recent.indexed) ...[
            if (i > 0) const Divider(height: 1, indent: 64),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _toneFor(r.section).bg(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  iconFor(r.section),
                  color: _toneFor(r.section).fg(context),
                  size: 21,
                ),
              ),
              title: Text(
                r.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                r.kind,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Text(
                agoText(r.updated),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              onTap: () => onEditRecord(r),
            ),
          ],
        ],
      ),
    );
  }
}

const dayFull = [
  'Душанбе',
  'Сешанбе',
  'Чоршанбе',
  'Панҷшанбе',
  'Ҷумъа',
  'Шанбе',
  'Якшанбе',
];

Tone _toneFor(int section) => switch (section) {
  7 || 2 || 34 => Tones.blue,
  9 || 19 || 35 || 25 => Tones.teal,
  12 => Tones.red,
  33 || 10 => Tones.purple,
  _ => Tones.amber,
};
