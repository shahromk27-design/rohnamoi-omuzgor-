// lib/namuna/namuna_detail_page.dart
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../office.dart';
import '../open_in_office.dart' as launcher;
import '../office_tpl/docx_template.dart';
import '../office_tpl/xlsx_template.dart';
import '../ui/app_theme.dart';
import '../ui/common.dart';
import '../ui/tpl/tpl_preview.dart';
import 'namuna_actions.dart';
import 'namuna_cards.dart';
import 'namuna_models.dart';
import 'namuna_repo.dart';
import 'namuna_sync.dart';

/// Саҳифаи як намуна: маълумот, пешнамоиш ва тугмаҳои Word/WPS.
class NamunaDetailPage extends StatefulWidget {
  const NamunaDetailPage({
    required this.template,
    required this.categoryTitle,
    super.key,
  });
  final DocTemplate template;
  final String categoryTitle;

  @override
  State<NamunaDetailPage> createState() => _NamunaDetailPageState();
}

class _NamunaDetailPageState extends State<NamunaDetailPage> {
  late final Future<Uint8List> bytes = NamunaRepo.downloadTemplate(
    widget.template,
  );
  bool busy = false;

  /// Ҳуҷҷатҳои ман, ки аз ҳамин намуна сохта шудаанд (Realtime).
  List<UserDoc> mine = const [];
  bool showMine = false;
  StreamSubscription<List<UserDoc>>? sub;

  DocTemplate get t => widget.template;

  @override
  void initState() {
    super.initState();
    sub = NamunaRepo.watchMyDocs().listen((all) {
      final list = [
        for (final d in all)
          if (d.templateId == t.id) d,
      ];
      setState(() {
        // Пас аз Ctrl+S ҳуҷҷати нав пайдо шуд — рӯйхат худкор кушода мешавад.
        if (list.length > mine.length && _savedHere) showMine = true;
        mine = list;
      });
    }, onError: (Object _) {});
  }

  /// Пас аз «Кушодан дар Word» — то нигоҳдории аввал рӯйхатро кушоем.
  bool _savedHere = false;

  @override
  void dispose() {
    sub?.cancel();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    await runAction(context, action);
    if (mounted) setState(() => busy = false);
  }

  Future<void> openInOffice() => _run(() async {
    final data = await bytes;
    final opened = await NamunaSync.openTemplate(t, widget.categoryTitle, data);
    _savedHere = true;
    if (!mounted) return;
    message(
      context,
      opened
          ? 'Дар Word/WPS кушода шуд. Ҳар бор Ctrl+S кунед — ҳуҷҷат худкор ба маъмурият меравад.'
          : 'Файл нигоҳ дошта шуд. Онро дар WPS пур кунед ва баъд «Фиристодани файли тайёр»-ро пахш кунед.',
    );
  });

  Future<void> sendReady() => _run(() async {
    final doc = await NamunaSync.pickAndSubmit(
      template: t,
      categoryTitle: widget.categoryTitle,
    );
    if (doc != null && mounted) {
      setState(() => showMine = true);
      message(context, '«${doc.title}» ба маъмурият фиристода шуд.');
    }
  });

  /// PDF танҳо барои хондан кушода мешавад (ба маъмурият намеравад).
  Future<void> openPdf() => _run(() async {
    await launcher.openInOffice('${safeName(t.title)}.pdf', await bytes);
  });

  Future<void> download() => _run(() async {
    await saveBytes('${safeName(t.title)}.${t.kind.extension}', await bytes);
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final due = t.dueDate;
    return Scaffold(
      appBar: AppBar(title: Text(t.title)),
      body: CenteredList(
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              NamunaBadge(widget.categoryTitle, Tones.purple),
              NamunaBadge(
                t.kind.label,
                t.kind.isPdf ? Tones.red : t.kind.isExcel ? Tones.teal : Tones.blue,
              ),
              if (t.isNew) const NamunaBadge('НАВ', Tones.red),
              if (due != null)
                NamunaBadge('Мӯҳлат: то ${shortDate(due)}', Tones.amber),
            ],
          ),
          if (t.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(t.description, style: const TextStyle(height: 1.5)),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (t.kind.editable) ...[
                FilledButton.icon(
                  onPressed: busy ? null : openInOffice,
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(
                    t.kind.isExcel
                        ? 'Кушодан дар Excel/WPS'
                        : 'Кушодан дар Word/WPS',
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : sendReady,
                  icon: const Icon(Icons.upload_file_rounded),
                  label: const Text('Фиристодани файли тайёр'),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => showMine = !showMine),
                  icon: Icon(
                    showMine
                        ? Icons.folder_open_rounded
                        : Icons.folder_shared_rounded,
                  ),
                  label: Text('Ҳуҷҷатҳои ман (${mine.length})'),
                ),
              ] else
                FilledButton.icon(
                  onPressed: busy ? null : openPdf,
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('Кушодан'),
                ),
              TextButton.icon(
                onPressed: busy ? null : download,
                icon: const Icon(Icons.download_rounded),
                label: const Text('Боргирӣ'),
              ),
            ],
          ),
          if (showMine && t.kind.editable) _mineBox(context),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Tones.blue.bg(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              t.kind.isPdf
                  ? 'Ин маводи PDF барои хондан аст. «Кушодан»-ро пахш кунед ё онро боргирӣ кунед.'
                  : NamunaSync.isDesktop
                  ? 'Ҳуҷҷат дар Word ё WPS айнан мисли файли маъмурият кушода мешавад. '
                        'Пур кунед ва Ctrl+S кунед — нусха худкор бо номи шумо ба маъмурият меравад. '
                        'Онро дар «Ҳуҷҷатҳои ман» мебинед.'
                  : 'Файлро нигоҳ доред, дар WPS пур кунед ва баъд «Фиристодани файли тайёр»-ро пахш кунед.',
              style: TextStyle(color: Tones.blue.fg(context), height: 1.45),
            ),
          ),
          if (t.kind.canPreview) ...[
            const SizedBox(height: 20),
            Text(
              'Пешнамоиш',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Намуди дақиқ (ҳошияҳо, расмҳо, шрифтҳо) — дар Word/WPS.',
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 10),
            FutureBuilder<Uint8List>(
              future: bytes,
              builder: (context, snap) {
                if (snap.hasError) {
                  return _note(context, 'Файл бор нашуд. Интернетро санҷед.');
                }
                final data = snap.data;
                if (data == null) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return _preview(context, data);
              },
            ),
          ],
        ],
      ),
    );
  }

  /// Рӯйхати «Ҳуҷҷатҳои ман» аз ҳамин намуна.
  Widget _mineBox(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Card(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Icon(Icons.task_alt_rounded, color: Tones.teal.fg(context)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Ҳуҷҷатҳои ман аз ин намуна',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Пӯшидан',
                  onPressed: () => setState(() => showMine = false),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          if (mine.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Text(
                'Ҳоло ҳуҷҷат нест. «Кушодан дар Word/WPS»-ро пахш кунед, '
                'маълумоти худро нависед ва Ctrl+S кунед — ҳуҷҷат худкор дар ин ҷо пайдо мешавад.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            )
          else
            for (final (i, d) in mine.indexed) ...[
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
  );

  Widget _preview(BuildContext context, Uint8List data) {
    try {
      return t.kind.isExcel
          ? XlsxPreview(XlsxTemplate.parse(data).preview(const {}))
          : DocxPreview(DocxTemplate.parse(data).preview(const {}));
    } catch (_) {
      return _note(
        context,
        'Пешнамоиш барои ин файл дастрас нест. «Кушодан дар Word/WPS»-ро пахш кунед.',
      );
    }
  }

  Widget _note(BuildContext context, String text) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Tones.amber.bg(context),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(text, style: TextStyle(color: Tones.amber.fg(context))),
  );
}
