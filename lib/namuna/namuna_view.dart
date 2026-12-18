// lib/namuna/namuna_view.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../cloud/auth_service.dart';
import '../cloud/supabase_config.dart';
import '../data.dart';
import '../office_tpl/roles.dart';
import '../ui/app_theme.dart';
import '../ui/common.dart';
import '../books/books_page.dart';
import 'admin/admin_page.dart';
import 'namuna_actions.dart';
import 'namuna_cards.dart';
import 'namuna_detail_page.dart';
import 'namuna_models.dart';
import 'namuna_parts.dart';
import 'namuna_repo.dart';
import 'namuna_sync.dart';

/// Саҳифаи «Намунаҳо»: категорияҳо ва ҳуҷҷатҳои маъмурият,
/// «Ҳуҷҷатҳои ман» бо ҳолат, пур кардан дар барнома ва асбобҳо.
class NamunaView extends StatefulWidget {
  const NamunaView({
    required this.sections,
    required this.onOpenSection,
    super.key,
  });
  final List<Section> sections;
  final Future<void> Function(int id) onOpenSection;

  @override
  State<NamunaView> createState() => _NamunaViewState();
}

class _NamunaViewState extends State<NamunaView> {
  List<DocCategory> categories = const [];
  List<DocTemplate> templates = const [];
  List<UserDoc> myDocs = const [];
  final subs = <StreamSubscription<Object?>>[];
  bool loaded = false;
  bool failed = false;
  bool manager = false;
  bool allDocs = false;
  String query = '';
  String? categoryId;

  static bool get cloudReady {
    if (!supabaseConfigured) return false;
    try {
      return AuthService.signedIn;
    } catch (_) {
      return false;
    }
  }

  @override
  void initState() {
    super.initState();
    subs.add(
      NamunaSync.events.listen((e) {
        if (mounted) message(context, e.text);
      }),
    );
    if (!cloudReady) return;
    void fail(Object _) {
      if (mounted) setState(() => failed = true);
    }

    subs
      ..add(
        NamunaRepo.watchCategories().listen(
          (v) => setState(() => categories = v),
          onError: fail,
        ),
      )
      ..add(
        NamunaRepo.watchTemplates().listen(
          (v) => setState(() {
            // Админ дар ин ҷо ҳамонро мебинад, ки омӯзгорон мебинанд.
            templates = [
              for (final t in v)
                if (t.published) t,
            ];
            loaded = true;
            failed = false;
          }),
          onError: fail,
        ),
      )
      ..add(
        NamunaRepo.watchMyDocs().listen(
          (v) => setState(() => myDocs = v),
          onError: fail,
        ),
      );
    Roles.load().then((_) {
      if (mounted) setState(() => manager = Roles.canManageTemplates);
    });
  }

  @override
  void dispose() {
    for (final s in subs) {
      s.cancel();
    }
    super.dispose();
  }

  String categoryTitle(String id) =>
      categories.where((c) => c.id == id).firstOrNull?.title ?? 'Дигар';

  bool get filtering => query.trim().isNotEmpty || categoryId != null;

  List<DocTemplate> inCategory(String id) => [
    for (final t in templates)
      if (t.categoryId == id && t.matches(query)) t,
  ];

  // ---------- Амалҳо ----------

  void openTemplate(DocTemplate t) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => NamunaDetailPage(
        template: t,
        categoryTitle: categoryTitle(t.categoryId),
      ),
    ),
  );

  void openAdmin() => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => const NamunaAdminPage()),
  );

  // ---------- Намуд ----------

  @override
  Widget build(BuildContext context) {
    final fresh = [
      for (final t in templates)
        if (t.isNew) t,
    ];
    final shownCategories = [
      for (final c in categories)
        if (categoryId == null || c.id == categoryId) c,
    ];
    final anyFound = shownCategories.any((c) => inCategory(c.id).isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _header(context),
        const SizedBox(height: 16),
        TextField(
          onChanged: (v) => setState(() => query = v),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search_rounded),
            hintText: 'Ҷустуҷӯ: ҳисобот, протокол, нақшаи дарс…',
          ),
        ),
        const SizedBox(height: 12),
        _chips(),
        if (!cloudReady)
          _note(
            context,
            'Барои дидани намунаҳои маъмурият ба ҳисоби худ ворид шавед.',
          )
        else if (failed)
          _note(context, 'Пайваст ба база нашуд. Интернетро санҷед.')
        else if (!loaded)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else ...[
          const SizedBox(height: 14),
          NamunaStats(
            total: templates.length,
            fresh: fresh.length,
            mine: myDocs.length,
          ),
          if (!filtering && fresh.isNotEmpty) ...[
            const NamunaHeading(
              text: 'Нав аз маъмурият',
              icon: Icons.auto_awesome_rounded,
              tone: Tones.red,
            ),
            _templateGrid(fresh.take(6).toList()),
          ],
          if (!filtering && myDocs.isNotEmpty) _myDocs(context),
        ],
        if (!filtering) ...[
          const SizedBox(height: 18),
          _booksCard(context),
          const NamunaHeading(
            text: 'Пур кардан дар барнома',
            icon: Icons.edit_document,
            tone: Tones.purple,
          ),
          const FillDocCards(),
        ],
        if (loaded && !failed) ...[
          for (final c in shownCategories) ..._categoryBlock(context, c),
          if (filtering && !anyFound)
            _note(context, 'Намуна ёфт нашуд. Калимаи дигарро санҷед.'),
        ],
        NamunaTools(sections: widget.sections, onOpen: widget.onOpenSection),
      ],
    );
  }

  Widget _header(BuildContext context) => Row(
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
            Text('Ҳуҷҷатро интихоб кунед, дар Word/WPS пур кунед ва Ctrl+S'),
          ],
        ),
      ),
      if (manager)
        FilledButton.icon(
          onPressed: openAdmin,
          icon: const Icon(Icons.admin_panel_settings_rounded, size: 18),
          label: const Text('Панели идора'),
        ),
    ],
  );

  Widget _chips() => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      ChoiceChip(
        label: const Text('Ҳама'),
        selected: categoryId == null,
        onSelected: (_) => setState(() => categoryId = null),
      ),
      for (final c in categories)
        ChoiceChip(
          avatar: Icon(categoryIcon(c.icon), size: 16),
          label: Text(c.title),
          selected: categoryId == c.id,
          onSelected: (_) =>
              setState(() => categoryId = categoryId == c.id ? null : c.id),
        ),
    ],
  );

  Widget _myDocs(BuildContext context) {
    final list = allDocs ? myDocs : myDocs.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NamunaHeading(
          text: 'Ҳуҷҷатҳои ман',
          icon: Icons.task_alt_rounded,
          tone: Tones.teal,
          count: myDocs.length,
          trailing: [
            if (myDocs.length > 5)
              TextButton(
                onPressed: () => setState(() => allDocs = !allDocs),
                child: Text(allDocs ? 'Камтар' : 'Ҳама'),
              ),
          ],
        ),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (i, d) in list.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 64),
                MyDocTile(
                  doc: d,
                  onOpen: () => openMyDocAction(context, d),
                  onReplace: () => replaceMyDocAction(context, d),
                  onDelete: () => deleteMyDocAction(context, d),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _categoryBlock(BuildContext context, DocCategory c) {
    final list = inCategory(c.id);
    if (list.isEmpty) return const [];
    return [
      NamunaHeading(
        text: c.title,
        icon: categoryIcon(c.icon),
        tone: categoryTone(c.color),
        count: list.length,
      ),
      _templateGrid(list),
    ];
  }

  Widget _templateGrid(List<DocTemplate> list) => namunaGrid(
    count: list.length,
    height: 136,
    builder: (context, i) {
      final t = list[i];
      return TemplateCard(
        template: t,
        subtitle: categoryTitle(t.categoryId),
        onTap: () => openTemplate(t),
      );
    },
  );

  /// Даромадгоҳ ба «Китобҳои дарсӣ» (синфҳои 1–11).
  Widget _booksCard(BuildContext context) => Material(
    color: Tones.red.bg(context),
    borderRadius: BorderRadius.circular(18),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute(builder: (_) => const BooksPage()),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Tones.red.fg(context),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.menu_book_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Китобҳои дарсӣ',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Tones.red.fg(context),
                    ),
                  ),
                  Text(
                    'Синфҳои 1–11 · ҳамаи фанҳо · PDF',
                    style: TextStyle(color: Tones.red.fg(context)),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: Tones.red.fg(context)),
          ],
        ),
      ),
    ),
  );

  Widget _note(BuildContext context, String text) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Tones.blue.bg(context),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, style: TextStyle(color: Tones.blue.fg(context))),
  );
}
