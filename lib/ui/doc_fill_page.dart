// lib/ui/doc_fill_page.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../office.dart';
import '../open_in_office.dart';
import '../profile/autofill.dart';
import '../richdoc/doc_view.dart';
import '../richdoc/docx_writer.dart';
import '../richdoc/fillable_docs.dart';
import 'common.dart';

/// Пур кардани ҳуҷҷат (ифтихорнома, маълумотнома) дар дохили барнома.
/// Дар компютер: чап — майдонҳо, рост — ҳуҷҷати зинда (ҳамон тавре ки дар Word мешавад).
/// Дар телефон: ду ҷадвал — «Пур кардан» ва «Намуди ҳуҷҷат».
/// Маълумоти воридшуда барои дафъаи оянда нигоҳ дошта мешавад; мактаб, директор ва шаҳр
/// аз «Маълумоти ман» (Профил) худкор гузошта мешаванд.
class DocFillPage extends StatefulWidget {
  const DocFillPage({required this.doc, super.key});
  final FillableDoc doc;
  @override
  State<DocFillPage> createState() => _DocFillPageState();
}

class _DocFillPageState extends State<DocFillPage> {
  late final Map<String, TextEditingController> fields = {
    for (final f in widget.doc.fields)
      f.key: TextEditingController(text: f.initial),
  };
  bool busy = false;

  String get storageKey => 'fill_${widget.doc.id}';
  Map<String, String> get values => {
    for (final e in fields.entries) e.key: e.value.text,
  };

  @override
  void initState() {
    super.initState();
    restore();
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Маълумоти дафъаи гузашта ва «Маълумоти ман»-ро (мактаб, директор, шаҳр) мегузорад.
  Future<void> restore() async {
    final values = await fillValues(widget.doc);
    if (!mounted) return;
    setState(() {
      for (final e in values.entries) {
        fields[e.key]?.text = e.value;
      }
    });
  }

  Future<void> remember() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(values));
  }

  String get fileName {
    final who = (fields['ba_kas']?.text ?? '').trim();
    return safeName(
      who.isEmpty ? widget.doc.title : '${widget.doc.title} - $who',
    );
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    await runAction(context, () async {
      await remember();
      await action();
    });
    if (mounted) setState(() => busy = false);
  }

  Future<void> openWord() => run(() async {
    final opened = await openInOffice(
      '$fileName.docx',
      richDocx(widget.doc.build(values)),
    );
    if (mounted) {
      message(
        context,
        opened
            ? 'Ҳуҷҷат дар Word / WPS кушода шуд.'
            : 'Файл боргирӣ шуд. Онро дар Word ё WPS кушоед.',
      );
    }
  });

  Future<void> download() => run(
    () => saveBytes('$fileName.docx', richDocx(widget.doc.build(values))),
  );

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
    // Пас аз тоза кардан — танҳо пешфарзҳо ва маълумоти профил мемонанд.
    await restore();
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final appBar = AppBar(
      title: Text(widget.doc.title),
      actions: [
        IconButton(
          tooltip: 'Тоза кардан',
          onPressed: busy ? null : clear,
          icon: const Icon(Icons.restart_alt_rounded),
        ),
        IconButton(
          tooltip: 'Боргирӣ (.docx)',
          onPressed: busy ? null : download,
          icon: const Icon(Icons.download_rounded),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12, left: 4),
          child: FilledButton.icon(
            onPressed: busy ? null : openWord,
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
            label: Text(wide ? 'Кушодан дар Word / WPS' : 'Word'),
          ),
        ),
      ],
      bottom: busy
          ? const PreferredSize(
              preferredSize: Size.fromHeight(3),
              child: LinearProgressIndicator(minHeight: 3),
            )
          : (wide
                ? null
                : const TabBar(
                    tabs: [
                      Tab(text: 'Пур кардан'),
                      Tab(text: 'Намуди ҳуҷҷат'),
                    ],
                  )),
    );

    if (wide) {
      return Scaffold(
        appBar: appBar,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 400, child: _form()),
            const VerticalDivider(width: 1),
            Expanded(child: _preview()),
          ],
        ),
      );
    }
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: appBar,
        body: TabBarView(children: [_form(), _preview()]),
      ),
    );
  }

  Widget _form() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        'Майдонҳоро пур кунед — ҳуҷҷат ҳамон лаҳза нав мешавад.',
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 14),
      for (final f in widget.doc.fields)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextField(
            controller: fields[f.key],
            minLines: f.multiline ? 3 : 1,
            maxLines: f.multiline ? 6 : 1,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: f.label,
              hintText: f.hint.isEmpty ? null : f.hint,
              alignLabelWithHint: f.multiline,
            ),
          ),
        ),
    ],
  );

  Widget _preview() => Container(
    color: Theme.of(
      context,
    ).colorScheme.surfaceContainerHighest.withValues(alpha: .5),
    child: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: DocView(widget.doc.build(values)),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Дар Word / WPS ҳуҷҷат маҳз ҳамин тавр кушода мешавад.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}
