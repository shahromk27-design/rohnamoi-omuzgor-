// lib/ui/dashboard.dart
import 'package:flutter/material.dart';
import '../data.dart';
import 'ai_panel.dart';
import 'common.dart';
import 'editor_page.dart';
import 'home_view.dart';
import 'section_page.dart';
import 'settings_view.dart';
import 'video_panel.dart';

/// Саҳифаи асосӣ бо 5 ҷадвал: Асосӣ, Бахшҳо, Видео, Зеҳни сунъӣ, Танзимот.
class Dashboard extends StatefulWidget {
  const Dashboard(
    this.workspace,
    this.sections, {
    required this.onTheme,
    super.key,
  });
  final Workspace workspace;
  final List<Section> sections;
  final VoidCallback onTheme;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final query = TextEditingController();
  int page = 0;
  Workspace get store => widget.workspace;
  Section section(int id) => widget.sections[id - 1];

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> openSection(int id) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => SectionPage(store, section(id))),
    );
    if (mounted) setState(() {});
  }

  Future<void> edit(Section category, {Record? record}) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditorPage(store, category, record: record),
      ),
    );
    if (mounted) setState(() {});
  }

  void goto(int next) => setState(() {
    FocusManager.instance.primaryFocus?.unfocus();
    query.clear();
    page = next;
  });

  Future<void> reports() async {
    final id = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final id in [9, 19, 35])
              ListTile(
                leading: const Icon(Icons.bar_chart),
                title: Text(section(id).title),
                onTap: () => Navigator.pop(context, id),
              ),
          ],
        ),
      ),
    );
    if (id != null && mounted) await openSection(id);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Row(
          children: [
            const Icon(Icons.menu_book_rounded, color: gold),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Роҳнамои омӯзгор',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            if (wide) ...[
              const Spacer(),
              SizedBox(width: 340, child: search(dense: true)),
            ],
          ],
        ),
        actions: [
          const ExcludeSemantics(
            child: Text('🇹🇯', style: TextStyle(fontSize: 20)),
          ),
          IconButton(
            tooltip: 'Реҷаи равшанӣ',
            onPressed: widget.onTheme,
            icon: Icon(
              store.light
                  ? Icons.dark_mode_outlined
                  : Icons.light_mode_outlined,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1440),
            child: Column(
              children: [
                if (!wide)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                    child: search(),
                  ),
                Expanded(
                  child: ListView(
                    key: PageStorageKey(page),
                    padding: EdgeInsets.fromLTRB(
                      wide ? 28 : 14,
                      16,
                      wide ? 28 : 14,
                      22,
                    ),
                    children: switch (page) {
                      1 => catalog(),
                      2 => [VideoPanel(store)],
                      3 => [AiPanel(store, widget.sections)],
                      4 => [SettingsView(store, onTheme: widget.onTheme)],
                      _ => [
                        HomeView(
                          store: store,
                          wide: wide,
                          onOpenSection: openSection,
                          onNewLesson: () => edit(section(7)),
                          onEditRecord: (r) =>
                              edit(section(r.section), record: r),
                          onGoto: goto,
                          onReports: reports,
                        ),
                      ],
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: page,
        onDestinationSelected: goto,
        backgroundColor: theme.colorScheme.surface,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Асосӣ',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'Бахшҳо',
          ),
          NavigationDestination(
            icon: Icon(Icons.videocam_outlined),
            label: 'Видео',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome),
            label: 'Зеҳни сунъӣ',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Танзимот',
          ),
        ],
      ),
    );
  }

  Widget search({bool dense = false}) => TextField(
    controller: query,
    onChanged: (value) => setState(() {
      page = 1;
    }),
    decoration: InputDecoration(
      isDense: dense,
      contentPadding: const EdgeInsets.symmetric(vertical: 9),
      hintText: 'Ҷустуҷӯи бахшҳо',
      prefixIcon: const Icon(Icons.search),
      suffixIcon: query.text.isEmpty
          ? null
          : IconButton(
              tooltip: 'Тоза кардан',
              icon: const Icon(Icons.close),
              onPressed: () => setState(query.clear),
            ),
    ),
  );

  List<Widget> catalog() {
    final text = query.text.trim().toLowerCase();
    final items = widget.sections
        .where(
          (s) =>
              s.title.toLowerCase().contains(text) ||
              s.kinds.any((k) => k.toLowerCase().contains(text)),
        )
        .toList();
    return [
      heading('Ҳамаи ${widget.sections.length} бахш'),
      const SizedBox(height: 12),
      for (final s in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Panel(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(iconFor(s.id), color: accent(context)),
              title: Text('${s.id}. ${s.title}'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => openSection(s.id),
            ),
          ),
        ),
      if (items.isEmpty) const Text('Бахш ёфт нашуд.'),
    ];
  }
}
