// lib/richdoc/doc_view.dart
import 'package:flutter/material.dart';
import 'rich_doc.dart';

/// Пешнамоиши варақи A4 — ҳамон тавре ки дар Word кушода мешавад.
/// Варақ бо андозаи аслӣ (pt) кашида шуда, ба паҳнои экран хурд/калон карда мешавад.
class DocView extends StatelessWidget {
  const DocView(this.doc, {super.key});
  final RichDoc doc;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: pageWidth / pageHeight,
    child: FittedBox(
      fit: BoxFit.contain,
      child: Container(
        width: pageWidth,
        height: pageHeight,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .12),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            if (doc.border case final border?) _frame(border),
            Padding(
              padding: const EdgeInsets.all(pageMargin),
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: double.infinity,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final block in doc.blocks) _block(block)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// Ҳошияи дугона: хати ғафс дар берун, хати борик дар дарун (мисли Word).
  Widget _frame(DocBorder border) {
    final color = Color(0xFF000000 | border.color);
    return Positioned.fill(
      child: Padding(
        padding: EdgeInsets.all(border.inset),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: color, width: 2.2),
          ),
          padding: const EdgeInsets.all(1.6),
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: color, width: .75),
            ),
          ),
        ),
      ),
    );
  }

  Widget _block(DocBlock block) => switch (block) {
    DocPara p => _para(p),
    DocSign s => _sign(s),
  };

  TextAlign _align(DocAlign a) => switch (a) {
    DocAlign.left => TextAlign.left,
    DocAlign.center => TextAlign.center,
    DocAlign.right => TextAlign.right,
    DocAlign.justify => TextAlign.justify,
  };

  TextStyle _style(DocRun r) => TextStyle(
    fontFamily: docFont,
    fontFamilyFallback: const ['Tajik'],
    fontSize: r.size,
    height: 1.15,
    fontWeight: r.bold ? FontWeight.bold : FontWeight.normal,
    fontStyle: r.italic ? FontStyle.italic : FontStyle.normal,
    decoration: r.underline ? TextDecoration.underline : null,
    color: Color(0xFF000000 | r.color),
  );

  Widget _para(DocPara p) {
    final text = Text.rich(
      TextSpan(
        children: [
          for (final r in p.runs) TextSpan(text: r.text, style: _style(r)),
        ],
      ),
      textAlign: _align(p.align),
    );
    return Padding(
      padding: EdgeInsets.only(top: p.before, bottom: p.after),
      child: p.fill == null
          ? text
          : Container(color: Color(0xFF000000 | p.fill!), child: text),
    );
  }

  Widget _sign(DocSign s) => Padding(
    padding: EdgeInsets.only(top: s.before, bottom: s.after),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: Text(s.left.text, style: _style(s.left))),
        Text(s.right.text, style: _style(s.right), textAlign: TextAlign.right),
      ],
    ),
  );
}
