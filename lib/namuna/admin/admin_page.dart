// lib/namuna/admin/admin_page.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../../books/admin_books_tab.dart';
import '../../chat/support_service.dart';
import '../../office_tpl/roles.dart';
import '../namuna_models.dart';
import '../namuna_repo.dart';
import 'admin_categories_tab.dart';
import 'admin_docs_tab.dart';
import 'admin_helpers_tab.dart';
import 'admin_support_tab.dart';
import 'admin_templates_tab.dart';

/// «Панели идораи Намунаҳо» — танҳо барои admin ва ёрдамчӣ (editor).
/// Ёрдамчиён ҷадвали «Ёрдамчиён»-ро намебинанд.
class NamunaAdminPage extends StatefulWidget {
  const NamunaAdminPage({super.key});
  @override
  State<NamunaAdminPage> createState() => _NamunaAdminPageState();
}

class _NamunaAdminPageState extends State<NamunaAdminPage> {
  List<DocCategory> categories = const [];
  List<DocTemplate> templates = const [];
  List<UserDoc> docs = const [];
  List<SupportThread> threads = const [];
  final subs = <StreamSubscription<Object?>>[];

  bool get allowed => Roles.canManageTemplates;
  bool get isAdmin => Roles.cloudRole == 'admin';

  @override
  void initState() {
    super.initState();
    if (!allowed) return;
    subs
      ..add(
        NamunaRepo.watchCategories().listen(
          (v) => setState(() => categories = v),
          onError: (Object _) {},
        ),
      )
      ..add(
        NamunaRepo.watchTemplates().listen(
          (v) => setState(() => templates = v),
          onError: (Object _) {},
        ),
      )
      ..add(
        NamunaRepo.watchAllDocs().listen(
          (v) => setState(() => docs = v),
          onError: (Object _) {},
        ),
      )
      ..add(
        SupportService.watchThreads().listen(
          (v) => setState(() => threads = v),
          onError: (Object _) {},
        ),
      );
  }

  @override
  void dispose() {
    for (final s in subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!allowed) {
      return Scaffold(
        appBar: AppBar(title: const Text('Панели идора')),
        body: const Center(child: Text('Ин саҳифа танҳо барои маъмурият аст.')),
      );
    }
    final fresh = docs.where((d) => d.status == DocStatus.sent).length;
    final questions = threads.fold(0, (sum, t) => sum + t.unread);
    final tabs = [
      const Tab(icon: Icon(Icons.folder_rounded), text: 'Категорияҳо'),
      const Tab(icon: Icon(Icons.description_rounded), text: 'Намунаҳо'),
      Tab(
        icon: Badge(
          isLabelVisible: fresh > 0,
          label: Text('$fresh'),
          child: const Icon(Icons.inbox_rounded),
        ),
        text: 'Ҳуҷҷатҳо',
      ),
      Tab(
        icon: Badge(
          isLabelVisible: questions > 0,
          label: Text('$questions'),
          child: const Icon(Icons.support_agent_rounded),
        ),
        text: 'Мушовир',
      ),
      const Tab(icon: Icon(Icons.menu_book_rounded), text: 'Китобҳо'),
      if (isAdmin)
        const Tab(icon: Icon(Icons.groups_rounded), text: 'Ёрдамчиён'),
    ];
    final views = [
      AdminCategoriesTab(categories: categories, templates: templates),
      AdminTemplatesTab(categories: categories, templates: templates),
      AdminDocsTab(docs: docs),
      AdminSupportTab(threads: threads),
      const AdminBooksTab(),
      if (isAdmin) const AdminHelpersTab(),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Панели идораи Намунаҳо'),
          bottom: TabBar(tabs: tabs, isScrollable: true),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: TabBarView(children: views),
          ),
        ),
      ),
    );
  }
}
