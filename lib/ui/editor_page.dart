// lib/ui/editor_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../content/templates.dart';
import '../data.dart';
import '../office.dart';
import '../reports/report_sheet.dart';
import 'ai_panel.dart';
import 'common.dart';
import 'dialogs.dart';

class EditorPage extends StatefulWidget {
  const EditorPage(
    this.store,
    this.section, {
    this.record,
    this.initialKind,
    this.source,
    this.initialFields,
    super.key,
  });
  final Workspace store;
  final Section section;
  final Record? record;
  final String? initialKind, source;
  final Map<String, String>? initialFields;
  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  final form = GlobalKey<FormState>();
  late Record? existing = widget.record;
  late final title = TextEditingController(text: existing?.title ?? '');
  late String kind = widget.section.kinds.contains(existing?.kind)
      ? existing!.kind
      : widget.initialKind ?? widget.section.kinds.first;
  late final Map<String, TextEditingController> controllers = {
    for (final key in widget.section.fields)
      key: TextEditingController(
        text:
            existing?.fields[key] ??
            widget.initialFields?[key] ??
            (key == 'Матн' ? widget.source : null) ??
            (existing == null
                ? templateFor(widget.section.id, kind)[key]
                : null) ??
            '',
      ),
  };
  bool busy = false;
  bool dirty = false;

  @override
  void dispose() {
    title.dispose();
    for (final c in controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Record snapshot() => Record.create(
    widget.section.id,
    title.text.trim().isEmpty ? kind : title.text.trim(),
    kind,
    {for (final e in controllers.entries) e.key: e.value.text},
    id: existing?.id,
  );

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    await runAction(context, () async {
      final item = snapshot();
      await widget.store.save(item);
      if (mounted) {
        setState(() {
          existing = item;
          dirty = false;
        });
        message(context, 'Сабт нигоҳ дошта шуд.');
      }
    });
    if (mounted) setState(() => busy = false);
  }

  /// Ҳангоми иваз кардани навъ, майдонҳои холӣ ё қолаби кӯҳнаро бо қолаби нав иваз мекунад.
  void applyTemplate(String from, String to) {
    final before = templateFor(widget.section.id, from);
    final after = templateFor(widget.section.id, to);
    for (final entry in controllers.entries) {
      final text = entry.value.text;
      if (text.isEmpty || text == before[entry.key]) {
        entry.value.text = after[entry.key] ?? '';
      }
    }
  }

  /// Майдонҳои холиро аз қолаби тайёр пур мекунад.
  void fillEmpty() {
    final template = templateFor(widget.section.id, kind);
    var filled = 0;
    for (final entry in controllers.entries) {
      final text = template[entry.key];
      if (entry.value.text.trim().isEmpty && text != null) {
        entry.value.text = text;
        filled++;
      }
    }
    setState(() => dirty = dirty || filled > 0);
    message(
      context,
      filled > 0
          ? '$filled майдон аз қолаб пур шуд.'
          : 'Майдони холӣ барои қолаб нест.',
    );
  }

  Future<void> output(String extension) => runAction(context, () async {
    final item = snapshot();
    final report = item.section == 9;
    final text = report ? reportText(item) : item.asText();
    final bytes = switch (extension) {
      'pdf' => await pdfFile(item.title, text),
      'xlsx' when report => reportWorkbook(item),
      'docx' when report => wordFile(text),
      _ => exportRecord(item, extension),
    };
    await saveBytes('${safeName(item.title)}.$extension', bytes);
  });

  @override
  Widget build(BuildContext context) {
    final office = widget.section.id == 37;
    final sheet = office && kind == widget.section.kinds.last;
    final sectionId = widget.section.id;
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop &&
            await confirm(
              context,
              'Бастани таҳриргар',
              'Тағйироти захиранашуда аз даст меравад.',
            ) &&
            context.mounted) {
          setState(() => dirty = false);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) Navigator.pop(context);
          });
        }
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyP, control: true): () =>
              runAction(context, () => printRecord(snapshot())),
          const SingleActivator(LogicalKeyboardKey.keyP, meta: true): () =>
              runAction(context, () => printRecord(snapshot())),
          const SingleActivator(LogicalKeyboardKey.keyS, control: true): save,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: AppBar(
              title: Text(existing == null ? 'Сабти нав' : 'Таҳрири сабт'),
              actions: [
                IconButton(
                  tooltip: 'Захира',
                  onPressed: busy ? null : save,
                  icon: const Icon(Icons.save_outlined),
                ),
              ],
            ),
            body: Form(
              key: form,
              onChanged: () {
                if (!dirty) setState(() => dirty = true);
              },
              child: CenteredList(
                children: [
                  heading(widget.section.title),
                  const SizedBox(height: 12),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: title,
                          maxLength: 160,
                          decoration: const InputDecoration(
                            labelText: 'Номи сабт',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? 'Номи сабтро ворид кунед'
                              : null,
                        ),
                        if (widget.section.kinds.length > 1) ...[
                          DropdownButtonFormField<String>(
                            initialValue: kind,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Қолаб',
                            ),
                            items: widget.section.kinds
                                .map(
                                  (value) => DropdownMenuItem(
                                    value: value,
                                    child: Text(
                                      value,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (selected) {
                              if (selected != null) {
                                if (existing == null) {
                                  applyTemplate(kind, selected);
                                }
                                setState(() {
                                  kind = selected;
                                  dirty = true;
                                });
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (sheet)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Ҳар сатр як қатори ҷадвал аст. Сутунҳоро бо Tab ё тугмаи «Сутун» ҷудо кунед.',
                            ),
                          ),
                        if (sheet)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () {
                                final input = controllers['Матн']!;
                                final selection = input.selection;
                                final start = selection.isValid
                                    ? selection.start
                                    : input.text.length;
                                final end = selection.isValid
                                    ? selection.end
                                    : start;
                                input.value = TextEditingValue(
                                  text: input.text.replaceRange(
                                    start,
                                    end,
                                    '\t',
                                  ),
                                  selection: TextSelection.collapsed(
                                    offset: start + 1,
                                  ),
                                );
                                setState(() => dirty = true);
                              },
                              icon: const Icon(Icons.view_column_outlined),
                              label: const Text('Сутун'),
                            ),
                          ),
                        for (final entry in controllers.entries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 11),
                            child: TextFormField(
                              controller: entry.value,
                              minLines: office ? 10 : 1,
                              maxLines: office ? 22 : 5,
                              style: sheet
                                  ? const TextStyle(fontFamily: 'monospace')
                                  : null,
                              decoration: InputDecoration(
                                labelText: entry.key,
                                alignLabelWithHint: true,
                              ),
                            ),
                          ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: busy ? null : save,
                              icon: const Icon(Icons.save_outlined),
                              label: const Text('Нигоҳ доштан'),
                            ),
                            if (!sheet)
                              OutlinedButton(
                                onPressed: () => output('docx'),
                                child: const Text('Word'),
                              ),
                            if (!office || sheet)
                              OutlinedButton(
                                onPressed: () => output('xlsx'),
                                child: Text(
                                  sectionId == 9
                                      ? 'Excel (ҷадвал бо формула)'
                                      : 'Excel',
                                ),
                              ),
                            if (hasTemplates(sectionId))
                              OutlinedButton.icon(
                                onPressed: fillEmpty,
                                icon: const Icon(Icons.auto_fix_high_outlined),
                                label: const Text('Пур кардан аз қолаб'),
                              ),
                            OutlinedButton(
                              onPressed: () => output('pdf'),
                              child: const Text('PDF'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => runAction(
                                context,
                                () => printRecord(snapshot()),
                              ),
                              icon: const Icon(Icons.print_outlined),
                              label: const Text('Чоп'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  shareDialog(context, snapshot().asText()),
                              icon: const Icon(Icons.chat_outlined),
                              label: const Text('WhatsApp'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => Navigator.push<void>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => Scaffold(
                                    appBar: AppBar(
                                      title: const Text('Зеҳни сунъӣ'),
                                    ),
                                    body: CenteredList(
                                      children: [
                                        AiPanel(widget.store, [
                                          widget.section,
                                        ], initial: title.text),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.auto_awesome),
                              label: const Text('Бо ёвар омода кардан'),
                            ),
                            if (sectionId == 25)
                              OutlinedButton.icon(
                                onPressed: () => runAction(context, () async {
                                  final uri = Uri.tryParse(
                                    controllers['Пайванди PDF']!.text.trim(),
                                  );
                                  if (uri == null ||
                                      uri.scheme != 'https' ||
                                      uri.host.isEmpty ||
                                      uri.userInfo.isNotEmpty) {
                                    throw const FormatException(
                                      'Пайванди боэътимоди HTTPS ба PDF ворид кунед.',
                                    );
                                  }
                                  await openLink(uri);
                                }),
                                icon: const Icon(Icons.picture_as_pdf_outlined),
                                label: const Text('Кушодани PDF'),
                              ),
                            if (sectionId == 22)
                              OutlinedButton.icon(
                                onPressed: () => runAction(context, () async {
                                  final to = controllers['Гиранда']!.text
                                      .trim();
                                  if (!RegExp(
                                    r'^[^\s@,?&#]+@[^\s@,?&#]+\.[^\s@,?&#]+$',
                                  ).hasMatch(to)) {
                                    throw const FormatException(
                                      'Нишонии почтаи гиранда нодуруст аст.',
                                    );
                                  }
                                  if (await confirm(
                                        context,
                                        'Гиранда $to',
                                        '${controllers['Мавзӯъ']!.text}\n\n${controllers['Матн']!.text}',
                                      ) &&
                                      context.mounted) {
                                    final subject = Uri.encodeComponent(
                                      controllers['Мавзӯъ']!.text,
                                    );
                                    final body = Uri.encodeComponent(
                                      controllers['Матн']!.text,
                                    );
                                    await openLink(
                                      Uri.parse(
                                        'mailto:${Uri.encodeComponent(to)}?subject=$subject&body=$body',
                                      ),
                                    );
                                  }
                                }),
                                icon: const Icon(Icons.mail_outline),
                                label: const Text('Кушодани почта'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
