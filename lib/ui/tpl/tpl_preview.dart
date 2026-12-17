// lib/ui/tpl/tpl_preview.dart
import 'package:flutter/material.dart';
import '../../office_tpl/placeholders.dart';
import '../../office_tpl/preview_model.dart';

const _amberBg = Color(0xffFFF1C9);
const _amberFg = Color(0xff8A5A00);

/// Пешнамоиши ҳуҷҷати Word — мисли варақ. Ҷойҳои пурнашуда зард нишон дода мешаванд.
/// Расмҳо, шаклҳо ва қуттиҳои матн дар пешнамоиш нестанд, вале дар Word/WPS мемонанд.
class DocxPreview extends StatelessWidget {
  const DocxPreview(this.blocks, {super.key});
  final List<PreviewBlock> blocks;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(36, 32, 36, 36),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .12),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (blocks.isEmpty)
            const Text(
              'Ҳуҷҷат холӣ аст',
              style: TextStyle(color: Colors.black54),
            ),
          for (final b in blocks) _block(b),
        ],
      ),
    ),
  );

  static Widget _block(PreviewBlock b) => switch (b) {
    PreviewPara p => _para(p),
    PreviewTable t => _table(t),
  };

  static Widget _para(PreviewPara p) {
    if (p.isEmpty) return const SizedBox(height: 10);
    final text = Text.rich(
      TextSpan(children: [for (final r in p.runs) ..._spans(r)]),
      textAlign: switch (p.align) {
        PreviewAlign.center => TextAlign.center,
        PreviewAlign.right => TextAlign.right,
        PreviewAlign.justify => TextAlign.justify,
        PreviewAlign.left => TextAlign.left,
      },
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: p.fill == null
          ? text
          : Container(color: Color(0xFF000000 | p.fill!), child: text),
    );
  }

  /// Матни run; ҷойҳои {{…}}/___ (пурнашуда) — бо заминаи зард.
  static List<InlineSpan> _spans(PreviewRun r) {
    final style = TextStyle(
      fontFamily: 'Times New Roman',
      fontFamilyFallback: const ['Tajik'],
      color: r.color == null ? Colors.black87 : Color(0xFF000000 | r.color!),
      fontSize: (r.size ?? 11).clamp(7.0, 48.0).toDouble() * 1.25,
      fontWeight: r.bold ? FontWeight.bold : FontWeight.normal,
      fontStyle: r.italic ? FontStyle.italic : FontStyle.normal,
      decoration: r.underline ? TextDecoration.underline : null,
      height: 1.3,
    );
    final spans = <InlineSpan>[];
    var last = 0;
    for (final m in placeholderPattern.allMatches(r.text)) {
      if (m.start > last) {
        spans.add(
          TextSpan(text: r.text.substring(last, m.start), style: style),
        );
      }
      spans.add(
        TextSpan(
          text: m.group(0),
          style: style.copyWith(
            backgroundColor: _amberBg,
            color: _amberFg,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
      last = m.end;
    }
    if (last < r.text.length) {
      spans.add(TextSpan(text: r.text.substring(last), style: style));
    }
    return spans;
  }

  static Widget _table(PreviewTable t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Table(
      border: TableBorder.all(color: Colors.black45, width: .8),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        for (final row in t.rows)
          if (row.isNotEmpty)
            TableRow(
              children: [
                for (var i = 0; i < _maxCols(t); i++)
                  Padding(
                    padding: const EdgeInsets.all(5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: i < row.length
                          ? [for (final p in row[i]) _para(p)]
                          : const [SizedBox()],
                    ),
                  ),
              ],
            ),
      ],
    ),
  );

  /// Table дар Flutter ҳамаи сатрҳоро бо як шумораи сутун мехоҳад.
  static int _maxCols(PreviewTable t) =>
      t.rows.fold(1, (m, r) => r.length > m ? r.length : m);
}

/// Пешнамоиши Excel: ҷадвалҳо бо сарлавҳаи сутунҳо (A, B, C…) ва рақами сатрҳо.
class XlsxPreview extends StatefulWidget {
  const XlsxPreview(this.sheets, {super.key});
  final List<PreviewSheet> sheets;
  @override
  State<XlsxPreview> createState() => _XlsxPreviewState();
}

class _XlsxPreviewState extends State<XlsxPreview> {
  int index = 0;

  static String _colName(int i) {
    var n = i + 1;
    var s = '';
    while (n > 0) {
      final r = (n - 1) % 26;
      s = String.fromCharCode(65 + r) + s;
      n = (n - 1) ~/ 26;
    }
    return s;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sheets.isEmpty) return const Text('Варақ ёфт нашуд');
    final sheet = widget.sheets[index.clamp(0, widget.sheets.length - 1)];
    final cols = sheet.cells.fold<int>(
      1,
      (m, r) => r.length > m ? r.length : m,
    );
    final rows = sheet.cells.length;
    const head = TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w700,
      color: Colors.black54,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.sheets.length > 1)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < widget.sheets.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6, bottom: 8),
                    child: ChoiceChip(
                      label: Text(widget.sheets[i].name),
                      selected: i == index,
                      onSelected: (_) => setState(() => index = i),
                    ),
                  ),
              ],
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black26),
            borderRadius: BorderRadius.circular(6),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultColumnWidth: const IntrinsicColumnWidth(),
              border: TableBorder.all(
                color: const Color(0xffD5D9E0),
                width: .8,
              ),
              children: [
                TableRow(
                  decoration: const BoxDecoration(color: Color(0xffEEF1F5)),
                  children: [
                    const SizedBox(width: 36, height: 24),
                    for (var c = 0; c < cols; c++)
                      Padding(
                        padding: const EdgeInsets.all(4),
                        child: Center(child: Text(_colName(c), style: head)),
                      ),
                  ],
                ),
                for (var r = 0; r < rows; r++)
                  TableRow(
                    children: [
                      Container(
                        color: const Color(0xffEEF1F5),
                        padding: const EdgeInsets.all(4),
                        child: Center(child: Text('${r + 1}', style: head)),
                      ),
                      for (var c = 0; c < cols; c++) _cell(sheet, r, c),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Формулаҳо (ƒ) дар Excel / WPS ҳангоми кушодан ҳисоб мешаванд.',
          style: TextStyle(fontSize: 11.5, color: Colors.black54),
        ),
      ],
    );
  }

  Widget _cell(PreviewSheet sheet, int r, int c) {
    final row = sheet.cells[r];
    final text = c < row.length ? row[c] : '';
    final formula = sheet.formulas.contains((r, c));
    final placeholder = hasPlaceholder(text);
    return Container(
      constraints: const BoxConstraints(minWidth: 70, maxWidth: 240),
      color: placeholder ? _amberBg : null,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: Text(
        formula && text.isEmpty ? 'ƒ' : text,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          color: placeholder
              ? _amberFg
              : (formula ? const Color(0xff185FA5) : Colors.black87),
          fontWeight: placeholder || formula
              ? FontWeight.w700
              : FontWeight.normal,
        ),
      ),
    );
  }
}
