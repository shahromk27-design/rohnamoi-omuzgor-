// lib/ui/tpl/tpl_fill_page.dart
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../office.dart';
import '../../office_tpl/docx_template.dart';
import '../../office_tpl/filled_store.dart';
import '../../office_tpl/preview_model.dart';
import '../../office_tpl/template_store.dart';
import '../../office_tpl/xlsx_template.dart';
import '../../open_in_office.dart';
import '../../profile/my_info.dart';
import '../../richdoc/fillable_docs.dart' show today;
import '../app_theme.dart';
import '../common.dart';
import '../dialogs.dart';
import 'tpl_preview.dart';

/// Пур кардани намунаи боршуда (Word/Excel) дар барнома.
/// Чап — майдонҳо, рост — пешнамоиши зинда. «Кушодан дар Word/WPS/Excel» файли АСЛИРО
/// бо маълумоти шумо мекушояд — формат айнан мемонад.
/// «Нигоҳ доштан» — ба «Ҳуҷҷатҳои ман» ва ба навбати фиристодан ба admin.
class TplFillPage extends StatefulWidget {
  const TplFillPage({required this.template, this.filled, super.key});
  final UploadedTemplate template;

  /// Агар дода шавад — ҳуҷҷати пештар нигоҳдошта кушода мешавад (таҳрир).
  final FilledDoc? filled;

  @override
  State<TplFillPage> createState() => _TplFillPageState();
}

class _TplFillPageState extends State<TplFillPage> {
  DocxTemplate? docx;
  XlsxTemplate? xlsx;
  String? error;
  final title = TextEditingController();
  final fields = <String, TextEditingController>{};
  List<PreviewBlock> blocks = const [];
  List<PreviewSheet> sheets = const [];
  FilledDoc? saved;
  bool dirty = false;
  bool busy = false;
  Timer? debounce;

  UploadedTemplate get tpl => widget.template;
  bool get isWord => tpl.kind == TplKind.docx;
  Map<String, String> get values => {
    for (final e in fields.entries) e.key: e.value.text,
  };
  int get remaining => fields.values.where((c) => c.text.trim().isEmpty).length;

  @override
  void initState() {
    super.initState();
    saved = widget.filled;
    load();
  }

  @override
  void dispose() {
    debounce?.cancel();
    title.dispose();
    for (final c in fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> load() async {
    try {
      final bytes = await TemplateStore.bytes(tpl.id);
      if (bytes == null) {
        throw const FormatException(
          'Файли намуна ёфт нашуд. Онро аз нав бор кунед.',
        );
      }
      final names = isWord
          ? (docx = DocxTemplate.parse(bytes)).fields
          : (xlsx = XlsxTemplate.parse(bytes)).fields;
      final info = await MyInfo.load();
      final previous = widget.filled?.values;
      for (final name in names) {
        final value = previous != null
            ? (previous[name] ?? '')
            : (_auto(name, info) ?? '');
        fields[name] = TextEditingController(text: value);
      }
      title.text = widget.filled?.title ?? '${tpl.title} — ${today()}';
      refresh();
    } on FormatException catch (e) {
      error = e.message;
    } catch (_) {
      error = 'Намунаро кушодан имкон надошт.';
    }
    if (mounted) setState(() {});
  }

  /// Пуркунии худкор аз «Маълумоти ман» аз рӯи номи майдон.
  static String? _auto(String field, MyInfo i) {
    final f = field.toLowerCase();
    String? pick(String v) => v.trim().isEmpty ? null : v.trim();
    if (f.contains('сана')) return today();
    if (f.contains('мактаб') || f.contains('муассиса')) return pick(i.school);
    if (f.contains('директор')) return pick(i.director);
    if (f.contains('шаҳр') || f.contains('ноҳия')) return pick(i.city);
    if (f.contains('телефон')) return pick(i.phone);
    if (f.contains('омӯзгор')) return pick(i.fullName);
    if (f == 'фан' || f.startsWith('фан ') || f.contains('фанҳо')) {
      return pick(i.subjects);
    }
    return null;
  }

  void refresh() {
    if (isWord) {
      blocks = docx?.preview(values) ?? const [];
    } else {
      sheets = xlsx?.preview(values) ?? const [];
    }
  }

  void changed() {
    dirty = true;
    debounce?.cancel();
    debounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(refresh);
    });
    setState(() {});
  }

  Uint8List fillBytes() => isWord ? docx!.fill(values) : xlsx!.fill(values);

  String get fileName {
    final name = safeName(
      title.text.trim().isEmpty ? tpl.title : title.text.trim(),
    );
    return '$name.${tpl.extension}';
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    await runAction(context, action);
    if (mounted) setState(() => busy = false);
  }

  Future<void> save() => run(() async {
    final isNew = saved == null;
    final doc =
        saved ??
        FilledDoc(
          id: FilledStore.newId(),
          templateId: tpl.id,
          title: '',
          values: const {},
          updated: DateTime.now(),
        );
    doc
      ..title = title.text.trim().isEmpty ? tpl.title : title.text.trim()
      ..values = values;
    saved = await FilledStore.save(doc, isNew: isNew);
    dirty = false;
    if (mounted) {
      message(
        context,
        'Нигоҳ дошта шуд. Нусха ба навбати фиристодан ба маъмурият гузошта шуд.',
      );
    }
  });

  Future<void> openOffice() => run(() async {
    final opened = await openInOffice(fileName, fillBytes());
    if (mounted) {
      message(
        context,
        opened
            ? 'Ҳуҷҷат дар ${isWord ? 'Word / WPS' : 'Excel / WPS'} кушода шуд.'
            : 'Файл боргирӣ шуд.',
      );
    }
  });

  Future<void> download() => run(() => saveBytes(fileName, fillBytes()));

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final ready = docx != null || xlsx != null;
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirm(
              context,
              'Тағйирот нигоҳ дошта нашудааст',
              'Бе нигоҳ доштан мебароед? Маълумоти воридшуда гум мешавад.',
            ) &&
            context.mounted) {
          setState(() => dirty = false);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) Navigator.pop(context);
          });
        }
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              tpl.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            bottom: !ready || wide
                ? (busy
                      ? const PreferredSize(
                          preferredSize: Size.fromHeight(3),
                          child: LinearProgressIndicator(minHeight: 3),
                        )
                      : null)
                : const TabBar(
                    tabs: [
                      Tab(text: 'Пур кардан'),
                      Tab(text: 'Намуди ҳуҷҷат'),
                    ],
                  ),
            actions: ready
                ? [
                    IconButton(
                      tooltip: 'Боргирӣ (.${tpl.extension})',
                      onPressed: busy ? null : download,
                      icon: const Icon(Icons.download_rounded),
                    ),
                    IconButton(
                      tooltip: 'Нигоҳ доштан',
                      onPressed: busy ? null : save,
                      icon: const Icon(Icons.save_outlined),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 12, left: 4),
                      child: FilledButton.icon(
                        onPressed: busy ? null : openOffice,
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: Text(
                          wide
                              ? 'Кушодан дар ${isWord ? 'Word / WPS' : 'Excel / WPS'}'
                              : (isWord ? 'Word' : 'Excel'),
                        ),
                      ),
                    ),
                  ]
                : null,
          ),
          body: error != null
              ? _error()
              : !ready
              ? const Center(child: CircularProgressIndicator())
              : wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 400, child: _form()),
                    const VerticalDivider(width: 1),
                    Expanded(child: _preview()),
                  ],
                )
              : TabBarView(children: [_form(), _preview()]),
        ),
      ),
    );
  }

  Widget _error() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 46,
            color: Tones.red.fg(context),
          ),
          const SizedBox(height: 10),
          Text(
            error!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );

  Widget _form() {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _notice(
          Icons.send_outlined,
          Tones.blue,
          'Пас аз «Нигоҳ доштан» нусхаи пурраи ҳуҷҷат ба маъмурияти мактаб фиристода мешавад.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: title,
          onChanged: (_) => changed(),
          decoration: const InputDecoration(
            labelText: 'Номи ҳуҷҷат',
            prefixIcon: Icon(Icons.title_rounded),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                'Майдонҳо · ${fields.length}',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ),
            if (fields.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: (remaining == 0 ? Tones.teal : Tones.amber).bg(
                    context,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  remaining == 0 ? '✓ Ҳама пур шуд' : 'Боқӣ: $remaining',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: (remaining == 0 ? Tones.teal : Tones.amber).fg(
                      context,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (fields.isEmpty)
          _notice(
            Icons.info_outline_rounded,
            Tones.amber,
            'Дар ин намуна ҷойи пуркунӣ ({{…}} ё ___) нест. Онро ҳамин тавр дар ${isWord ? 'Word' : 'Excel'} кушоед.',
          ),
        for (final e in fields.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              controller: e.value,
              onChanged: (_) => changed(),
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: e.key,
                suffixIcon: e.value.text.trim().isEmpty
                    ? Icon(
                        Icons.edit_note_rounded,
                        color: Tones.amber.fg(context),
                      )
                    : Icon(
                        Icons.check_circle_outline_rounded,
                        color: Tones.teal.fg(context),
                      ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text(
          'Ҷойҳои {{…}} ва ___ бо маълумоти шумо иваз мешаванд. Мактаб, директор ва сана аз «Профил» худкор гузошта мешаванд.',
          style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _notice(IconData icon, Tone tone, String text) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: tone.bg(context),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(icon, color: tone.fg(context), size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: tone.fg(context), fontSize: 13),
          ),
        ),
      ],
    ),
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
            constraints: const BoxConstraints(maxWidth: 820),
            child: isWord ? DocxPreview(blocks) : XlsxPreview(sheets),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isWord
              ? 'Пешнамоиш сода карда шудааст. Дар Word / WPS ҳуҷҷат бо ҳамаи рангҳо, ҷадвалҳо ва расмҳо айнан кушода мешавад.'
              : 'Дар Excel / WPS ҷадвал бо ҳамаи рангҳо, ҳошияҳо ва формулаҳо айнан кушода мешавад.',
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
