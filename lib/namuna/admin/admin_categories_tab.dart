// lib/namuna/admin/admin_categories_tab.dart
import 'package:flutter/material.dart';
import '../../ui/common.dart';
import '../../ui/dialogs.dart';
import '../namuna_cards.dart';
import '../namuna_models.dart';
import '../namuna_repo.dart';
import 'admin_dialogs.dart';
import 'admin_repo.dart';

/// Ҷадвали «Категорияҳо»: сохтан, таҳрир, тартиб ва нест кардан.
class AdminCategoriesTab extends StatelessWidget {
  const AdminCategoriesTab({
    required this.categories,
    required this.templates,
    super.key,
  });
  final List<DocCategory> categories;
  final List<DocTemplate> templates;

  int countOf(String id) => templates.where((t) => t.categoryId == id).length;

  Future<void> add(BuildContext context) async {
    final form = await showCategoryDialog(context);
    if (form == null || !context.mounted) return;
    await runAction(
      context,
      () => NamunaRepo.saveCategory(
        title: form.title,
        icon: form.icon,
        color: form.color,
        sort: categories.length + 1,
      ),
    );
  }

  Future<void> edit(BuildContext context, DocCategory c) async {
    final form = await showCategoryDialog(context, initial: c);
    if (form == null || !context.mounted) return;
    await runAction(
      context,
      () => NamunaRepo.saveCategory(
        id: c.id,
        title: form.title,
        icon: form.icon,
        color: form.color,
        sort: c.sort,
      ),
    );
  }

  Future<void> remove(BuildContext context, DocCategory c) async {
    final n = countOf(c.id);
    final ok = await confirm(
      context,
      'Нест кардани категория',
      n == 0
          ? '«${c.title}» нест карда мешавад.'
          : '«${c.title}» ва $n намунаи он барои ҳама нест карда мешаванд.',
    );
    if (ok && context.mounted) {
      await runAction(context, () => NamunaRepo.deleteCategory(c.id));
    }
  }

  Future<void> move(BuildContext context, int index, int delta) async {
    final list = [...categories];
    final item = list.removeAt(index);
    list.insert(index + delta, item);
    await runAction(context, () => AdminRepo.saveOrder(list));
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              'Категорияҳо ${categories.length}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
          ),
          FilledButton.icon(
            onPressed: () => add(context),
            icon: const Icon(Icons.create_new_folder_outlined),
            label: const Text('Категорияи нав'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (categories.isEmpty)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Text('Ҳоло категория нест.', textAlign: TextAlign.center),
        ),
      for (final (i, c) in categories.indexed)
        Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: categoryTone(c.color).bg(context),
              child: Icon(
                categoryIcon(c.icon),
                color: categoryTone(c.color).fg(context),
              ),
            ),
            title: Text(
              c.title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('${countOf(c.id)} намуна'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Боло',
                  onPressed: i == 0 ? null : () => move(context, i, -1),
                  icon: const Icon(Icons.arrow_upward_rounded),
                ),
                IconButton(
                  tooltip: 'Поён',
                  onPressed: i == categories.length - 1
                      ? null
                      : () => move(context, i, 1),
                  icon: const Icon(Icons.arrow_downward_rounded),
                ),
                IconButton(
                  tooltip: 'Таҳрир',
                  onPressed: () => edit(context, c),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Нест кардан',
                  onPressed: () => remove(context, c),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ),
        ),
    ],
  );
}
