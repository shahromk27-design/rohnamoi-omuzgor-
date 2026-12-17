// lib/ui/template_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../content/section_groups.dart';
import '../content/template_catalog.dart';
import '../data.dart';
import '../office.dart';
import '../open_in_office.dart';
import 'app_theme.dart';
import 'common.dart';
import 'dialogs.dart';

/// Саҳифаи намуна — ТАНҲО БАРОИ ХОНДАН.
/// Омӯзгор ҳуҷҷатро мебинад ва онро дар Word / WPS Office мекушояд,
/// боргирӣ мекунад, чоп мекунад ё ба WhatsApp мефиристад.
/// Пур кардани ҷойҳои «___» дар худи Word / WPS анҷом дода мешавад.
class TemplatePage extends StatefulWidget {
  const TemplatePage({required this.item, super.key});
  final TemplateItem item;
  @override
  State<TemplatePage> createState() => _TemplatePageState();
}

class _TemplatePageState extends State<TemplatePage> {
  bool busy = false;
  TemplateItem get item => widget.item;

  /// Намуна ҳамчун сабт — барои Word, PDF ва чоп аз функсияҳои мавҷуда истифода мешавад.
  Record get record => Record.create(item.section.id, item.kind, item.kind, {
    for (final field in item.section.fields)
      field: (item.fields[field] ?? '').trim().isEmpty
          ? '___'
          : item.fields[field]!,
  });

  String get fileName => safeName(item.kind);

  /// Шумораи ҷойҳои «___», ки омӯзгор дар Word пур мекунад.
  int get blanks => item.section.fields
      .map((f) => '___'.allMatches(record.fields[f] ?? '').length)
      .fold(0, (a, b) => a + b);

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    await runAction(context, action);
    if (mounted) setState(() => busy = false);
  }

  Future<void> openWord() => run(() async {
    final opened = await openInOffice(
      '$fileName.docx',
      exportRecord(record, 'docx'),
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

  Future<void> download() =>
      run(() => saveBytes('$fileName.docx', exportRecord(record, 'docx')));

  Future<void> printDoc() => run(() => printRecord(record));

  Future<void> savePdf() => run(() async {
    await saveBytes(
      '$fileName.pdf',
      await pdfFile(record.title, record.asText()),
    );
  });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 760;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyP, control: true): printDoc,
        const SingleActivator(LogicalKeyboardKey.keyP, meta: true): printDoc,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              item.kind,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            bottom: busy
                ? const PreferredSize(
                    preferredSize: Size.fromHeight(3),
                    child: LinearProgressIndicator(minHeight: 3),
                  )
                : null,
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    wide ? 24 : 16,
                    8,
                    wide ? 24 : 16,
                    32,
                  ),
                  children: [
                    _header(context),
                    const SizedBox(height: 16),
                    _actions(context, wide),
                    const SizedBox(height: 16),
                    _hint(context),
                    const SizedBox(height: 16),
                    _paper(context),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tone = toneForSection(item.section.id);
    return Row(
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: tone.bg(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            iconFor(item.section.id),
            color: tone.fg(context),
            size: 26,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.kind,
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${item.section.title} · №${item.section.id}',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _actions(BuildContext context, bool wide) {
    final main = FilledButton.icon(
      onPressed: busy ? null : openWord,
      icon: const Icon(Icons.open_in_new_rounded, size: 20),
      label: const Text('Кушодан дар Word / WPS'),
    );
    final others = [
      OutlinedButton.icon(
        onPressed: busy ? null : download,
        icon: const Icon(Icons.download_rounded, size: 18),
        label: const Text('Боргирӣ (.docx)'),
      ),
      OutlinedButton.icon(
        onPressed: busy ? null : savePdf,
        icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
        label: const Text('PDF'),
      ),
      OutlinedButton.icon(
        onPressed: busy ? null : printDoc,
        icon: const Icon(Icons.print_outlined, size: 18),
        label: const Text('Чоп'),
      ),
      OutlinedButton.icon(
        onPressed: busy ? null : () => shareDialog(context, record.asText()),
        icon: const Icon(Icons.chat_outlined, size: 18),
        label: const Text('WhatsApp'),
      ),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (wide) main else SizedBox(width: double.infinity, child: main),
        ...others,
      ],
    );
  }

  Widget _hint(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Tones.amber.bg(context),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        Icon(Icons.lightbulb_outline_rounded, color: Tones.amber.fg(context)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            blanks > 0
                ? 'Ҳуҷҷатро дар Word / WPS кушоед ва $blanks ҷойи «___»-ро бо маълумоти худ пур кунед.'
                : 'Ҳуҷҷатро дар Word / WPS кушоед ва маълумоти худро ворид кунед.',
            style: TextStyle(color: Tones.amber.fg(context)),
          ),
        ),
      ],
    ),
  );

  /// Ҳуҷҷат мисли варақ (танҳо барои хондан). Ҷойҳои «___» зард мебошанд.
  Widget _paper(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(28, 26, 28, 30),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Text(
                item.kind.toUpperCase(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  letterSpacing: .5,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Center(
              child: Text(
                'аз «___» ________ ${DateTime.now().year}',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 20),
            for (final field in item.section.fields) ...[
              Text(
                field,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              _highlighted(context, record.fields[field] ?? '___'),
              const SizedBox(height: 14),
            ],
          ],
        ),
      ),
    );
  }

  Widget _highlighted(BuildContext context, String text) {
    final base = TextStyle(
      fontSize: 14,
      height: 1.5,
      color: Theme.of(context).colorScheme.onSurface,
    );
    final mark = base.copyWith(
      color: Tones.amber.fg(context),
      backgroundColor: Tones.amber.bg(context),
      fontWeight: FontWeight.w700,
    );
    final parts = text.split('___');
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (final (i, part) in parts.indexed) ...[
            TextSpan(text: part),
            if (i < parts.length - 1) TextSpan(text: ' ___ ', style: mark),
          ],
        ],
      ),
    );
  }
}
