// lib/richdoc/docx_writer.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'rich_doc.dart';

/// RichDoc → файли Word (.docx) бо ҳамон рангҳо, андозаҳо ва ҳошия,
/// ки дар пешнамоиши барнома дида мешаванд. Дар Word ва WPS Office кушода мешавад.
Uint8List richDocx(RichDoc doc) {
  final body = StringBuffer();
  for (final block in doc.blocks) {
    switch (block) {
      case final DocPara p:
        body.write(_para(p));
      case final DocSign s:
        body.write(_sign(s));
    }
  }
  body.write(_section(doc.border));
  final document =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<w:document xmlns:w="$_w"><w:body>$body</w:body></w:document>';
  return _zip({
    '[Content_Types].xml':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '</Types>',
    '_rels/.rels':
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '</Relationships>',
    'word/document.xml': document,
  });
}

const _w = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';

/// 1 pt = 20 twip; ҳошияи 2 см = 1134 twip; паҳнои матн дар A4 = 9638 twip.
int _twip(double pt) => (pt * 20).round();
const _margin = 1134;
const _textWidth = 11906 - 2 * _margin;

String _hex(int color) => color.toRadixString(16).padLeft(6, '0').toUpperCase();

String _escape(String value) => value
    .replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

String _jc(DocAlign align) => switch (align) {
  DocAlign.left => 'left',
  DocAlign.center => 'center',
  DocAlign.right => 'right',
  DocAlign.justify => 'both',
};

String _run(DocRun r) {
  final size = (r.size * 2).round(); // Word андозаро бо ним-пункт мегирад.
  final props = StringBuffer()
    ..write(
      '<w:rFonts w:ascii="$docFont" w:hAnsi="$docFont" w:cs="$docFont" w:eastAsia="$docFont"/>',
    );
  if (r.bold) props.write('<w:b/><w:bCs/>');
  if (r.italic) props.write('<w:i/><w:iCs/>');
  props
    ..write('<w:color w:val="${_hex(r.color)}"/>')
    ..write('<w:sz w:val="$size"/><w:szCs w:val="$size"/>');
  if (r.underline) props.write('<w:u w:val="single"/>');
  final lines = r.text.split('\n');
  final content = [
    for (final (i, line) in lines.indexed) ...[
      if (i > 0) '<w:br/>',
      '<w:t xml:space="preserve">${_escape(line)}</w:t>',
    ],
  ].join();
  return '<w:r><w:rPr>$props</w:rPr>$content</w:r>';
}

String _spacing(double before, double after) =>
    '<w:spacing w:before="${_twip(before)}" w:after="${_twip(after)}" w:line="276" w:lineRule="auto"/>';

String _para(DocPara p) {
  final shading = p.fill == null
      ? ''
      : '<w:shd w:val="clear" w:color="auto" w:fill="${_hex(p.fill!)}"/>';
  return '<w:p><w:pPr>$shading${_spacing(p.before, p.after)}<w:jc w:val="${_jc(p.align)}"/></w:pPr>'
      '${p.runs.map(_run).join()}</w:p>';
}

/// Имзо: матни чап, табулятор то канори рост, матни рост.
String _sign(DocSign s) =>
    '<w:p><w:pPr><w:tabs><w:tab w:val="right" w:pos="$_textWidth"/></w:tabs>'
    '${_spacing(s.before, s.after)}<w:jc w:val="left"/></w:pPr>'
    '${_run(s.left)}<w:r><w:tab/></w:r>${_run(s.right)}</w:p>';

String _section(DocBorder? border) {
  final borders = border == null
      ? ''
      : () {
          final side =
              'w:val="thinThickSmallGap" w:sz="24" w:space="${border.inset.round().clamp(0, 31)}" w:color="${_hex(border.color)}"';
          return '<w:pgBorders w:offsetFrom="page">'
              '<w:top $side/><w:left $side/><w:bottom $side/><w:right $side/>'
              '</w:pgBorders>';
        }();
  return '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
      '<w:pgMar w:top="$_margin" w:right="$_margin" w:bottom="$_margin" w:left="$_margin" w:header="709" w:footer="709" w:gutter="0"/>'
      '$borders</w:sectPr>';
}

Uint8List _zip(Map<String, String> parts) {
  final archive = Archive();
  for (final entry in parts.entries) {
    final bytes = utf8.encode(entry.value);
    archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
  }
  return ZipEncoder().encodeBytes(archive);
}
