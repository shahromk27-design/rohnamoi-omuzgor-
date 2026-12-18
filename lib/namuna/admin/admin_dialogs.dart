// lib/namuna/admin/admin_dialogs.dart
import 'package:flutter/material.dart';
import '../namuna_cards.dart';
import '../namuna_models.dart';

/// Натиҷаи равзанаи категория.
typedef CategoryForm = ({String title, String icon, int color});

const categoryIcons = [
  'folder',
  'plan',
  'report',
  'official',
  'school',
  'room',
  'calendar',
];

/// Сохтан ё таҳрири категория: ном, иконка ва ранг.
Future<CategoryForm?> showCategoryDialog(
  BuildContext context, {
  DocCategory? initial,
}) => showDialog<CategoryForm>(
  context: context,
  builder: (_) => _CategoryDialog(initial),
);

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog(this.initial);
  final DocCategory? initial;
  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final title = TextEditingController(text: widget.initial?.title ?? '');
  late String icon = widget.initial?.icon ?? 'folder';
  late int color = widget.initial?.color ?? 0;
  String? error;

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  void save() {
    if (title.text.trim().isEmpty) {
      setState(() => error = 'Номи категорияро нависед.');
      return;
    }
    Navigator.pop<CategoryForm>(context, (
      title: title.text.trim(),
      icon: icon,
      color: color,
    ));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.initial == null ? 'Категорияи нав' : 'Таҳрири категория'),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: title,
            autofocus: true,
            decoration: InputDecoration(labelText: 'Ном', errorText: error),
            onSubmitted: (_) => save(),
          ),
          const SizedBox(height: 16),
          const Text('Иконка'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in categoryIcons)
                ChoiceChip(
                  label: Icon(categoryIcon(i), size: 20),
                  selected: icon == i,
                  onSelected: (_) => setState(() => icon = i),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Ранг'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            children: [
              for (var c = 0; c < 6; c++)
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => setState(() => color = c),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: categoryTone(c).bg(context),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: categoryTone(c).fg(context),
                        width: color == c ? 3 : 1,
                      ),
                    ),
                    child: color == c
                        ? Icon(
                            Icons.check_rounded,
                            size: 18,
                            color: categoryTone(c).fg(context),
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Бекор кардан'),
      ),
      FilledButton(onPressed: save, child: const Text('Нигоҳ доштан')),
    ],
  );
}

/// Натиҷаи равзанаи таҳрири намуна.
typedef TemplateForm = ({
  String categoryId,
  String title,
  String description,
  DateTime? due,
  bool published,
});

Future<TemplateForm?> showTemplateDialog(
  BuildContext context,
  DocTemplate t,
  List<DocCategory> categories,
) => showDialog<TemplateForm>(
  context: context,
  builder: (_) => _TemplateDialog(t, categories),
);

class _TemplateDialog extends StatefulWidget {
  const _TemplateDialog(this.t, this.categories);
  final DocTemplate t;
  final List<DocCategory> categories;
  @override
  State<_TemplateDialog> createState() => _TemplateDialogState();
}

class _TemplateDialogState extends State<_TemplateDialog> {
  late final title = TextEditingController(text: widget.t.title);
  late final description = TextEditingController(text: widget.t.description);
  late String categoryId = widget.t.categoryId;
  late DateTime? due = widget.t.dueDate;
  late bool published = widget.t.published;
  String? error;

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: due ?? now.add(const Duration(days: 7)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 366)),
    );
    if (d != null) setState(() => due = d);
  }

  void save() {
    if (title.text.trim().isEmpty) {
      setState(() => error = 'Номро нависед.');
      return;
    }
    Navigator.pop<TemplateForm>(context, (
      categoryId: categoryId,
      title: title.text.trim(),
      description: description.text.trim(),
      due: due,
      published: published,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final d = due;
    return AlertDialog(
      title: const Text('Таҳрири намуна'),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: widget.categories.any((c) => c.id == categoryId)
                    ? categoryId
                    : null,
                decoration: const InputDecoration(labelText: 'Категория'),
                items: [
                  for (final c in widget.categories)
                    DropdownMenuItem(value: c.id, child: Text(c.title)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => categoryId = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: title,
                decoration: InputDecoration(labelText: 'Ном', errorText: error),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: description,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'Шарҳ'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      d == null ? 'Мӯҳлат нест' : 'Мӯҳлат: то ${shortDate(d)}',
                    ),
                  ),
                  if (d != null)
                    IconButton(
                      tooltip: 'Хориҷ кардани мӯҳлат',
                      onPressed: () => setState(() => due = null),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  TextButton(onPressed: pickDate, child: const Text('Мӯҳлат')),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ба омӯзгорон намоён'),
                subtitle: const Text('Хомӯш — намуна пинҳон мешавад'),
                value: published,
                onChanged: (v) => setState(() => published = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Бекор кардан'),
        ),
        FilledButton(onPressed: save, child: const Text('Нигоҳ доштан')),
      ],
    );
  }
}
