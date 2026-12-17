// lib/office_tpl/docx_template.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';
import 'placeholders.dart';
import 'preview_model.dart';

const _w = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';

/// Намунаи Word (.docx) бо ҷойҳои {{…}} ва ___.
/// Пур кардан ФАЙЛИ АСЛИРО нигоҳ медорад ва танҳо матни ҷойҳоро иваз мекунад —
/// барои ҳамин рангҳо, ҷадвалҳо, расмҳо ва ҳошияҳо дар Word/WPS айнан мемонанд.
class DocxTemplate {
  DocxTemplate._(this._archive, this._parts, this.fields);

  final Archive _archive;

  /// Қисмҳои матнӣ бо тартиби собит: document.xml, баъд header/footer.
  final Map<String, String> _parts;

  /// Майдонҳои пуркунӣ бо тартиби пайдоиш.
  final List<String> fields;

  static const maxBytes = 10 * 1024 * 1024;

  static DocxTemplate parse(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw const FormatException('Файл аз 10 МБ калон аст.');
    }
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes, verify: true);
    } catch (_) {
      throw const FormatException(
        'Ин файл Word (.docx) нест ё вайрон шудааст.',
      );
    }
    if (archive.findFile('word/document.xml') == null) {
      throw const FormatException(
        'Дар файл ҳуҷҷати Word ёфт нашуд. Файли .docx интихоб кунед.',
      );
    }
    final extra =
        archive.files
            .where(
              (f) =>
                  f.isFile &&
                  RegExp(r'^word/(header|footer)\d*\.xml$').hasMatch(f.name),
            )
            .map((f) => f.name)
            .toList()
          ..sort();
    final parts = <String, String>{};
    for (final name in ['word/document.xml', ...extra]) {
      parts[name] = utf8.decode(archive.findFile(name)!.content);
    }
    final fields = <String>[];
    final blanks = BlankCounter();
    try {
      for (final xml in parts.values) {
        for (final p in _paragraphs(XmlDocument.parse(xml))) {
          collectFields(
            _texts(p).map((t) => t.innerText).join(),
            blanks,
            fields,
          );
        }
      }
    } on XmlException {
      throw const FormatException('Сохтори файли Word вайрон аст.');
    }
    return DocxTemplate._(archive, parts, fields);
  }

  /// Файли пуркардашуда (.docx).
  Uint8List fill(Map<String, String> values) {
    final blanks = BlankCounter();
    final filled = {
      for (final e in _parts.entries) e.key: _fillXml(e.value, values, blanks),
    };
    final out = Archive();
    for (final f in _archive.files) {
      if (!f.isFile) continue;
      final List<int> content = filled.containsKey(f.name)
          ? utf8.encode(filled[f.name]!)
          : f.content;
      out.addFile(ArchiveFile(f.name, content.length, content));
    }
    return ZipEncoder().encodeBytes(out);
  }

  /// Пешнамоиши ҳуҷҷат бо қиматҳои ҳозира (танҳо document.xml).
  List<PreviewBlock> preview(Map<String, String> values) {
    final blanks = BlankCounter();
    final xml = _fillXml(_parts['word/document.xml']!, values, blanks);
    final body = XmlDocument.parse(
      xml,
    ).rootElement.childElements.where((e) => _is(e, 'body')).firstOrNull;
    if (body == null) return const [];
    final blocks = <PreviewBlock>[];
    for (final e in body.childElements) {
      if (blocks.length >= 500) break;
      if (_is(e, 'p')) {
        blocks.add(_para(e));
      } else if (_is(e, 'tbl')) {
        blocks.add(_table(e));
      }
    }
    return blocks;
  }

  // ---------- Пур кардан ----------

  /// Дар ҳар сархат матнро аз ҳамаи w:t ҷамъ мекунад, ҷойҳоро меёбад ва иваз мекунад.
  /// Word як калимаро гоҳо ба чанд «run» тақсим мекунад ({{ дар яке, Ном дар дигаре) —
  /// барои ҳамин иваз дар сатҳи сархат анҷом мешавад, на дар сатҳи як w:t.
  static String _fillXml(
    String xml,
    Map<String, String> values,
    BlankCounter blanks,
  ) {
    final doc = XmlDocument.parse(xml);
    for (final p in _paragraphs(doc)) {
      final ts = _texts(p);
      if (ts.isEmpty) continue;
      final texts = [for (final t in ts) t.innerText];
      final full = texts.join();
      final matches = placeholderPattern.allMatches(full).toList();
      if (matches.isEmpty) continue;

      // Қиматҳо бо тартиби пеш (то рақами «Ҷойи холӣ N» дуруст бошад).
      final edits = <(int, int, String)>[];
      for (final m in matches) {
        final name = fieldName(m, blanks)!;
        final value = (values[name] ?? '').trim();
        if (value.isNotEmpty) edits.add((m.start, m.end, value));
      }
      if (edits.isEmpty) continue;

      final offsets = <int>[];
      var sum = 0;
      for (final t in texts) {
        offsets.add(sum);
        sum += t.length;
      }
      int owner(int position) {
        for (var i = texts.length - 1; i >= 0; i--) {
          if (position >= offsets[i]) return i;
        }
        return 0;
      }

      // Аз охир ба аввал — то ҷойҳои пешина вайрон нашаванд.
      for (final (start, end, value) in edits.reversed) {
        final a = owner(start);
        final b = owner(end - 1);
        final localStart = start - offsets[a];
        if (a == b) {
          texts[a] =
              texts[a].substring(0, localStart) +
              value +
              texts[a].substring(end - offsets[a]);
        } else {
          texts[a] = texts[a].substring(0, localStart) + value;
          for (var k = a + 1; k < b; k++) {
            texts[k] = '';
          }
          texts[b] = texts[b].substring(end - offsets[b]);
        }
      }
      for (var i = 0; i < ts.length; i++) {
        if (texts[i] == ts[i].innerText) continue;
        ts[i].children
          ..clear()
          ..add(XmlText(texts[i]));
        ts[i].setAttribute('xml:space', 'preserve');
      }
    }
    return doc.toXmlString();
  }

  static bool _is(XmlElement e, String local) =>
      e.name.local == local && e.name.namespaceUri == _w;

  static Iterable<XmlElement> _paragraphs(XmlNode node) =>
      node.descendants.whereType<XmlElement>().where((e) => _is(e, 'p'));

  /// Сархате, ки ин унсурро дорад (наздиктарин w:p).
  static XmlElement? _ownerParagraph(XmlElement e) {
    XmlNode? n = e.parent;
    while (n != null) {
      if (n is XmlElement && _is(n, 'p')) return n;
      n = n.parent;
    }
    return null;
  }

  /// Танҳо w:t-ҳои худи ҳамин сархат (на сархатҳои дохили қуттиҳои матн).
  static List<XmlElement> _texts(XmlElement p) => p.descendants
      .whereType<XmlElement>()
      .where((e) => _is(e, 't') && _ownerParagraph(e) == p)
      .toList();

  // ---------- Пешнамоиш ----------

  static XmlElement? _child(XmlElement? e, String local) =>
      e?.childElements.where((c) => _is(c, local)).firstOrNull;

  static String? _val(XmlElement? e) =>
      e?.getAttribute('w:val') ?? e?.getAttribute('val');

  static bool _on(XmlElement? e) {
    if (e == null) return false;
    final v = _val(e);
    return v == null || !(v == '0' || v == 'false' || v == 'none');
  }

  static int? _hex(String? v) {
    if (v == null || v == 'auto' || v.length != 6) return null;
    return int.tryParse(v, radix: 16);
  }

  static PreviewPara _para(XmlElement p) {
    final pPr = _child(p, 'pPr');
    final align = switch (_val(_child(pPr, 'jc'))) {
      'center' => PreviewAlign.center,
      'right' || 'end' => PreviewAlign.right,
      'both' || 'distribute' => PreviewAlign.justify,
      _ => PreviewAlign.left,
    };
    final fill = _hex(_child(pPr, 'shd')?.getAttribute('w:fill'));
    final runs = <PreviewRun>[];
    final rs = p.descendants.whereType<XmlElement>().where(
      (e) => _is(e, 'r') && _ownerParagraph(e) == p,
    );
    for (final r in rs) {
      final rPr = _child(r, 'rPr');
      final buffer = StringBuffer();
      for (final c in r.childElements) {
        if (_is(c, 't')) {
          buffer.write(c.innerText);
        } else if (_is(c, 'tab')) {
          buffer.write('    ');
        } else if (_is(c, 'br') || _is(c, 'cr')) {
          buffer.write('\n');
        }
      }
      if (buffer.isEmpty) continue;
      final size = double.tryParse(_val(_child(rPr, 'sz')) ?? '');
      runs.add(
        PreviewRun(
          buffer.toString(),
          bold: _on(_child(rPr, 'b')),
          italic: _on(_child(rPr, 'i')),
          underline: _on(_child(rPr, 'u')),
          color: _hex(_val(_child(rPr, 'color'))),
          size: size == null ? null : size / 2,
        ),
      );
    }
    return PreviewPara(runs, align: align, fill: fill);
  }

  static PreviewTable _table(XmlElement tbl) => PreviewTable([
    for (final tr in tbl.childElements.where((e) => _is(e, 'tr')).take(200))
      [
        for (final tc in tr.childElements.where((e) => _is(e, 'tc')).take(30))
          [
            for (final p in tc.childElements.where((e) => _is(e, 'p')))
              _para(p),
          ],
      ],
  ]);
}
