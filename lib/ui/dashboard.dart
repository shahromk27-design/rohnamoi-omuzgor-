// lib/ui/dashboard.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../chat/chat_models.dart';
import '../chat/chat_store.dart';
import '../cloud/auth_service.dart';
import '../cloud/supabase_config.dart';
import '../content/template_catalog.dart';
import '../data.dart';
import '../profile/my_info.dart';
import '../richdoc/fillable_docs.dart';
import 'ai_panel.dart';
import 'bottom_bar.dart';
import 'chat/chat_page.dart';
import 'common.dart';
import 'fx/fx_colors.dart';
import 'doc_fill_page.dart';
import 'editor_page.dart';
import 'home_dark.dart';
import 'profile/profile_page.dart';
import 'search_dialog.dart';
import 'template_page.dart';
import 'templates_view.dart';
import 'section_page.dart';
import 'video_panel.dart';

/// Саҳифаи асосӣ бо менюи поён: Асосӣ, Намунаҳо, Видеозанг, Чатҳо, Профил.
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
  int page = 0;
  String userName = '';

  /// Чатҳо дар ин ҷо нигоҳ дошта мешаванд — ҳангоми гузаштан байни саҳифаҳо гум намешаванд.
  final chats = ChatStore.demo();

  /// «Маълумоти ман» — барои салом (ном) ва акси профил дар саҳифаи асосӣ.
  MyInfo myInfo = const MyInfo();

  /// Номи салом: аввал аз Supabase, вагарна аз «Маълумоти ман».
  String get greetName => userName.isNotEmpty ? userName : myInfo.firstName;
  Workspace get store => widget.workspace;
  Section section(int id) => widget.sections[id - 1];

  @override
  void initState() {
    super.initState();
    loadName();
    loadLocal();
  }

  /// «Маълумоти ман» ва танзими «Камтар ҳаракат» аз ҳамин дастгоҳ.
  Future<void> loadLocal() async {
    final info = await MyInfo.load();
    await FxPrefs.load();
    if (mounted) setState(() => myInfo = info);
  }

  @override
  void dispose() {
    chats.dispose();
    super.dispose();
  }

  /// Тугмаҳои мушовир, ки берун аз чат мебаранд.
  Future<void> chatAction(HelperAction action) async {
    switch (action.target) {
      case HelperTarget.templates:
        goto(1);
      case HelperTarget.section:
        if (action.section != null) await openSection(action.section!);
      case HelperTarget.fill:
        for (final doc in fillableDocs) {
          if (doc.id == action.fillId) {
            await Navigator.push<void>(
              context,
              MaterialPageRoute(builder: (_) => DocFillPage(doc: doc)),
            );
          }
        }
      default:
        break;
    }
  }

  /// Номи корбар аз профили Supabase (агар ворид шуда бошад).
  Future<void> loadName() async {
    if (!supabaseConfigured) return;
    try {
      if (!AuthService.signedIn) return;
      final profile = await AuthService.profile();
      final name = (profile?.fullName ?? '').trim();
      // Танҳо номи аввал: «Муҳаммад Каримов» → «Муҳаммад».
      final first = name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;
      if (mounted && first.isNotEmpty) setState(() => userName = first);
    } catch (_) {
      // Бе интернет ё бе Supabase — салом бе ном.
    }
  }

  /// Ҷустуҷӯи умумӣ (Ctrl+K ё тугмаи ҷустуҷӯ).
  Future<void> search() async {
    final hit = await showSearchDialog(
      context,
      sections: widget.sections,
      records: store.records,
    );
    if (!mounted || hit == null) return;
    switch (hit) {
      case SectionHit(:final section):
        await openSection(section.id);
      case RecordHit(:final record):
        await edit(record);
    }
  }

  Future<void> openSection(int id) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => SectionPage(store, section(id))),
    );
    if (mounted) setState(() {});
  }

  Future<void> edit(Record record) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditorPage(store, section(record.section), record: record),
      ),
    );
    if (mounted) setState(() {});
  }

  /// Намунаро танҳо барои хондан мекушояд (Word / WPS, боргирӣ, чоп, WhatsApp).
  Future<void> useTemplate(TemplateItem item) => Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => TemplatePage(item: item)),
  );

  Future<void> newRecord(int id) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => EditorPage(store, section(id))),
    );
    if (mounted) setState(() {});
  }

  void openAi() => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Ёвари AI')),
        body: CenteredList(children: [AiPanel(store, widget.sections)]),
      ),
    ),
  );

  Future<void> reports() async {
    final id = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final id in [9, 19, 35])
              ListTile(
                leading: const Icon(Icons.bar_chart_rounded),
                title: Text(section(id).title),
                onTap: () => Navigator.pop(context, id),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (id != null && mounted) await openSection(id);
  }

  void goto(int next) => setState(() {
    FocusManager.instance.primaryFocus?.unfocus();
    page = next;
  });

  Widget content() => switch (page) {
    1 => TemplatesView(
      sections: widget.sections,
      onUse: useTemplate,
      onOpenSection: openSection,
    ),
    2 => VideoPanel(store),
    3 => const SizedBox.shrink(), // «Чатҳо» дар build() алоҳида кашида мешавад.
    4 =>
      const SizedBox.shrink(), // «Профил» дар build() алоҳида кашида мешавад.
    // Саҳифаи асосӣ (0) дар build() алоҳида кашида мешавад — HomeDark.
    _ => const SizedBox.shrink(),
  };

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= 1000;
    // Асосӣ ва Намунаҳо дар компютер васеъ (ду сутун), дигарон миёна.
    final maxWidth = !desktop
        ? 760.0
        : page == 0 || page == 1
        ? 1320.0
        : 980.0;
    final shortcuts = <ShortcutActivator, VoidCallback>{
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): search,
      const SingleActivator(LogicalKeyboardKey.keyK, meta: true): search,
    };
    // Саҳифаи асосӣ — тарҳи торик бо заминаи худ ва менюи шинокунанда (home_dark.dart).
    if (page == 0) {
      return CallbackShortcuts(
        bindings: shortcuts,
        child: Focus(
          autofocus: true,
          child: HomeDark(
            store: store,
            userName: greetName,
            photo: myInfo.photo,
            page: page,
            onSelectPage: goto,
            onOpenSection: openSection,
            onEditRecord: edit,
            onReports: reports,
            onOpenAi: openAi,
            onNewLesson: () => newRecord(7),
            onSearch: search,
            onTheme: widget.onTheme,
          ),
        ),
      );
    }
    // «Профил» — Liquid Glass бо заминаи худ ва менюи шинокунанда.
    if (page == 4) {
      return CallbackShortcuts(
        bindings: shortcuts,
        child: ProfilePage(
          store: store,
          chats: chats,
          page: page,
          onSelectPage: goto,
          onTheme: widget.onTheme,
          onInfoChanged: (info) => setState(() => myInfo = info),
          onOpenHelper: () => goto(3),
        ),
      );
    }
    // «Чатҳо» — Liquid Glass бо заминаи худ ва менюи шинокунанда.
    if (page == 3) {
      return CallbackShortcuts(
        bindings: shortcuts,
        child: ChatPage(
          store: chats,
          workspace: store,
          sections: widget.sections,
          page: page,
          onSelectPage: goto,
          onOpenAction: chatAction,
        ),
      );
    }
    return CallbackShortcuts(
      // Ctrl+K (дар Mac — Cmd+K) ҷустуҷӯи умумиро мекушояд.
      bindings: shortcuts,
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxWidth),
                child: ListView(
                  key: PageStorageKey(page),
                  // Поёни 48 — то охирин кортҳо зери менюи поён намонанд.
                  padding: EdgeInsets.fromLTRB(
                    desktop ? 32 : 16,
                    desktop ? 28 : 16,
                    desktop ? 32 : 16,
                    48,
                  ),
                  children: [content()],
                ),
              ),
            ),
          ),
          bottomNavigationBar: BottomBar(index: page, onSelect: goto),
        ),
      ),
    );
  }
}
