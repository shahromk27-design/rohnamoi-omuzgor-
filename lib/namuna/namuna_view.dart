// lib/namuna/namuna_view.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../cloud/auth_service.dart';
import '../cloud/supabase_config.dart';
import '../data.dart';
import '../office_tpl/roles.dart';
import '../ui/app_theme.dart';
import '../ui/common.dart';
import '../ui/dialogs.dart';
import 'namuna_cards.dart';
import 'namuna_detail_page.dart';
import 'namuna_models.dart';
import 'namuna_parts.dart';
import 'namuna_repo.dart';
import 'namuna_sync.dart';
import 'namuna_upload_dialog.dart';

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
            templates = v;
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

  Future<void> upload([String? inCategoryId]) async {
    if (categories.isEmpty) {
      message(context, 'Аввал «Категорияи нав» созед.');
      return;
    }
    if (await showNamunaUpload(context, categories, categoryId: inCategoryId) &&
        mounted) {
      message(context, 'Намуна бор шуд ва ба ҳамаи омӯзгорон намоён аст.');
    }
  }

  Future<void> deleteTemplate(DocTemplate t) async {
    if (!await confirm(
      context,
      'Нест кардани намуна',
      '«${t.title}» барои ҳамаи омӯзгорон нест карда мешавад.',
    )) {
      return;
    }
    if (mounted) await runAction(context, () => NamunaRepo.deleteTemplate(t));
  }

  Future<void> newCategory() async {
    final name = await ask(context, 'Категорияи нав', 'Номи категория');
    if (name == null || name.trim().isEmpty || !mounted) return;
    await runAction(
      context,
      () => NamunaRepo.saveCategory(
        title: name,
        color: categories.length,
        sort: categories.length + 1,
      ),
    );
  }

  Future<void> categoryMenu(DocCategory c) async {
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Иваз кардани ном'),
              onTap: () => Navigator.pop(context, 0),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Нест кардани категория'),
              onTap: () => Navigator.pop(context, 1),
            ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 0) {
      final name = await ask(
        context,
        'Номи категория',
        'Ном',
        initial: c.title,
      );
      if (name == null || name.trim().isEmpty || !mounted) return;
      await runAction(
        context,
        () => NamunaRepo.saveCategory(
          id: c.id,
          title: name,
          icon: c.icon,
          color: c.color,
          sort: c.sort,
        ),
      );
    } else {
      final ok = await confirm(
        context,
        'Нест кардани категория',
        '«${c.title}» ва ҳамаи намунаҳои он нест карда мешаванд.',
      );
      if (ok && mounted) {
        await runAction(context, () => NamunaRepo.deleteCategory(c.id));
      }
    }
  }

  Future<void> openMyDoc(UserDoc d) => runAction(context, () async {
    final opened = await NamunaSync.openMyDoc(d);
    if (mounted) {
      message(
        context,
        opened
            ? 'Дар Word/WPS кушода шуд. Пас аз ислоҳ Ctrl+S кунед.'
            : 'Файл нигоҳ дошта шуд. Пас аз ислоҳ «Фиристодани файли тайёр»-ро пахш кунед.',
      );
    }
  });

  Future<void> replaceMyDoc(UserDoc d) => runAction(context, () async {
    final doc = await NamunaSync.pickAndSubmit(replace: d);
    if (doc != null && mounted) {
      message(context, '«${doc.title}» (в${doc.version}) фиристода шуд.');
    }
  });

  Future<void> deleteMyDoc(UserDoc d) async {
    if (!await confirm(
      context,
      'Нест кардани ҳуҷҷат',
      '«${d.title}» аз «Ҳуҷҷатҳои ман» нест карда мешавад.',
    )) {
      return;
    }
    if (mounted) await runAction(context, () => NamunaRepo.deleteMyDoc(d));
  }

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
      if (manager) ...[
        OutlinedButton.icon(
          onPressed: newCategory,
          icon: const Icon(Icons.create_new_folder_outlined, size: 18),
          label: const Text('Категорияи нав'),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: upload,
          icon: const Icon(Icons.upload_rounded, size: 18),
          label: const Text('Бор кардани намуна'),
        ),
      ],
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
                  onOpen: () => openMyDoc(d),
                  onReplace: () => replaceMyDoc(d),
                  onDelete: () => deleteMyDoc(d),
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
    if (list.isEmpty && (!manager || filtering)) return const [];
    return [
      NamunaHeading(
        text: c.title,
        icon: categoryIcon(c.icon),
        tone: categoryTone(c.color),
        count: list.length,
        trailing: [
          if (manager) ...[
            IconButton(
              tooltip: 'Бор кардани намуна ба ин категория',
              onPressed: () => upload(c.id),
              icon: const Icon(Icons.add_rounded),
            ),
            IconButton(
              tooltip: 'Танзими категория',
              onPressed: () => categoryMenu(c),
              icon: const Icon(Icons.more_horiz_rounded),
            ),
          ],
        ],
      ),
      if (list.isEmpty)
        _note(context, 'Ҳоло намуна нест. «+»-ро пахш кунед.')
      else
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
        onDelete: manager ? () => deleteTemplate(t) : null,
      );
    },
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
