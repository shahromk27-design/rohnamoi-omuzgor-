// lib/office_tpl/xlsx_template.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:xml/xml.dart';
import 'placeholders.dart';
import 'preview_model.dart';

const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _rel =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

/// Намунаи Excel (.xlsx) бо ҷойҳои {{…}} ва ___ дар ячейкаҳо.
/// Файли аслӣ (рангҳо, ҳошияҳо, формулаҳо, паҳнои сутунҳо) нигоҳ дошта мешавад.
/// Агар ячейка танҳо як {{…}} дошта бошад ва қимат рақам бошад — ҳамчун РАҚАМ навишта
/// мешавад, то формулаҳо (SUM, AVERAGE…) онро ҳисоб кунанд. Excel/WPS ҳангоми
/// кушодан ҳамаи формулаҳоро аз нав ҳисоб мекунад.
class XlsxTemplate {
  XlsxTemplate._(this._archive, this._shared, this._sheets, this.fields);

  final Archive _archive;

  /// xl/sharedStrings.xml ё null.
  final String? _shared;

  /// Варақҳо бо тартиб: (ном, роҳ дар zip, xml).
  final List<(String, String, String)> _sheets;
  final List<String> fields;

  static const maxBytes = 10 * 1024 * 1024;

  static XlsxTemplate parse(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw const FormatException('Файл аз 10 МБ калон аст.');
    }
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes, verify: true);
    } catch (_) {
      throw const FormatException(
        'Ин файл Excel (.xlsx) нест ё вайрон шудааст.',
      );
    }
    final workbook = archive.findFile('xl/workbook.xml');
    if (workbook == null) {
      throw const FormatException(
        'Дар файл китоби Excel ёфт нашуд. Файли .xlsx интихоб кунед.',
      );
    }
    try {
      final sheets = _sheetList(archive, utf8.decode(workbook.content));
      final sharedFile = archive.findFile('xl/sharedStrings.xml');
      final shared = sharedFile == null
          ? null
          : utf8.decode(sharedFile.content);
      final fields = <String>[];
      final blanks = BlankCounter();
      if (shared != null) {
        for (final si in _all(XmlDocument.parse(shared), 'si')) {
          collectFields(_siText(si), blanks, fields);
        }
      }
      for (final (_, _, xml) in sheets) {
        for (final c in _all(
          XmlDocument.parse(xml),
          'c',
        ).where((c) => c.getAttribute('t') == 'inlineStr')) {
          collectFields(
            _all(c, 't').map((t) => t.innerText).join(),
            blanks,
            fields,
          );
        }
      }
      return XlsxTemplate._(archive, shared, sheets, fields);
    } on XmlException {
      throw const FormatException('Сохтори файли Excel вайрон аст.');
    }
  }

  /// Файли пуркардашуда (.xlsx).
  Uint8List fill(Map<String, String> values) {
    final (shared, sheets) = _filled(values);
    final changed = <String, String>{
      if (shared != null) 'xl/sharedStrings.xml': shared,
      for (final (_, path, xml) in sheets) path: xml,
    };
    final workbook = _part('xl/workbook.xml');
    if (workbook != null) changed['xl/workbook.xml'] = _recalcOnLoad(workbook);

    final out = Archive();
    for (final f in _archive.files) {
      if (!f.isFile) continue;
      // Занҷираи ҳисоб пас аз тағйир кӯҳна мешавад — Excel онро худаш аз нав месозад.
      if (f.name == 'xl/calcChain.xml') continue;
      final List<int> content = changed.containsKey(f.name)
          ? utf8.encode(changed[f.name]!)
          : f.content;
      out.addFile(ArchiveFile(f.name, content.length, content));
    }
    return ZipEncoder().encodeBytes(out);
  }

  String? _part(String name) {
    final f = _archive.findFile(name);
    return f == null ? null : utf8.decode(f.content);
  }

  /// Пешнамоиши варақҳо (то 200 сатр ва 30 сутун).
  List<PreviewSheet> preview(Map<String, String> values) {
    final (shared, sheets) = _filled(values);
    final strings = shared == null
        ? const <String>[]
        : [for (final si in _all(XmlDocument.parse(shared), 'si')) _siText(si)];
    final result = <PreviewSheet>[];
    for (final (name, _, xml) in sheets) {
      final grid = <List<String>>[];
      final formulas = <(int, int)>{};
      for (final c in _all(XmlDocument.parse(xml), 'c')) {
        final (row, col) = _ref(c.getAttribute('r') ?? '');
        if (row < 0 || row >= 200 || col < 0 || col >= 30) continue;
        while (grid.length <= row) {
          grid.add(<String>[]);
        }
        final line = grid[row];
        while (line.length <= col) {
          line.add('');
        }
        final type = c.getAttribute('t');
        final v = _first(c, 'v')?.innerText ?? '';
        if (_first(c, 'f') != null) formulas.add((row, col));
        line[col] = switch (type) {
          's' => () {
            final i = int.tryParse(v);
            return i != null && i >= 0 && i < strings.length ? strings[i] : '';
          }(),
          'inlineStr' => _all(c, 't').map((t) => t.innerText).join(),
          'b' => v == '1' ? 'TRUE' : 'FALSE',
          _ => _number(v),
        };
      }
      result.add(PreviewSheet(name, grid, formulas: formulas));
    }
    return result;
  }

  // ---------- Дарунӣ ----------

  /// Варақҳо аз workbook.xml + робитаҳо (rels).
  static List<(String, String, String)> _sheetList(
    Archive archive,
    String workbookXml,
  ) {
    final relsFile = archive.findFile('xl/_rels/workbook.xml.rels');
    final targets = <String, String>{};
    if (relsFile != null) {
      for (final r in XmlDocument.parse(
        utf8.decode(relsFile.content),
      ).descendants.whereType<XmlElement>()) {
        if (r.name.local != 'Relationship') continue;
        final id = r.getAttribute('Id');
        var target = r.getAttribute('Target') ?? '';
        if (id == null || target.isEmpty) continue;
        target = target.startsWith('/') ? target.substring(1) : 'xl/$target';
        targets[id] = target;
      }
    }
    final result = <(String, String, String)>[];
    for (final s in _all(XmlDocument.parse(workbookXml), 'sheet')) {
      final id =
          s.getAttribute('r:id') ?? s.getAttribute('id', namespace: _rel);
      final path = targets[id];
      final file = path == null ? null : archive.findFile(path);
      if (file == null) continue;
      result.add((
        s.getAttribute('name') ?? 'Варақ',
        path!,
        utf8.decode(file.content),
      ));
    }
    return result;
  }

  /// Пур кардан: sharedStrings ва ячейкаҳои inlineStr. Рақамҳо — ҳамчун рақам.
  (String?, List<(String, String, String)>) _filled(
    Map<String, String> values,
  ) {
    final blanks = BlankCounter();
    List<String> original = const [];
    final numericIndex = <int, String>{}; // индекси sharedString → рақам
    String? shared;
    if (_shared != null) {
      final doc = XmlDocument.parse(_shared);
      final sis = _all(doc, 'si').toList();
      original = [for (final si in sis) _siText(si)];
      for (var i = 0; i < sis.length; i++) {
        final text = original[i];
        if (!hasPlaceholder(text)) continue;
        final only = _onlyField.firstMatch(text);
        final filled = fillText(text, values, blanks);
        if (filled == text) continue;
        if (only != null) {
          final number = _asNumber(values[only.group(1)!.trim()] ?? '');
          if (number != null) numericIndex[i] = number;
        }
        _setSiText(sis[i], filled);
      }
      shared = doc.toXmlString();
    }
    final sheets = <(String, String, String)>[];
    for (final (name, path, xml) in _sheets) {
      final doc = XmlDocument.parse(xml);
      for (final c in _all(doc, 'c').toList()) {
        final type = c.getAttribute('t');
        if (type == 's' && numericIndex.isNotEmpty) {
          final v = _first(c, 'v');
          final i = int.tryParse(v?.innerText ?? '');
          if (v != null && i != null && numericIndex.containsKey(i)) {
            c.removeAttribute('t');
            v.children
              ..clear()
              ..add(XmlText(numericIndex[i]!));
          }
        } else if (type == 'inlineStr') {
          final ts = _all(c, 't').toList();
          if (ts.isEmpty) continue;
          final text = ts.map((t) => t.innerText).join();
          final filled = fillText(text, values, blanks);
          if (filled == text) continue;
          final only = _onlyField.firstMatch(text);
          final number = only == null
              ? null
              : _asNumber(values[only.group(1)!.trim()] ?? '');
          if (number != null) {
            // Ячейкаи матнӣ → ячейкаи рақамӣ (то формулаҳо ҳисоб кунанд).
            c.removeAttribute('t');
            c.children.removeWhere(
              (n) => n is XmlElement && n.name.local == 'is',
            );
            c.children.add(
              XmlElement(XmlName('v', c.name.prefix), const [], [
                XmlText(number),
              ]),
            );
            continue;
          }
          ts.first.children
            ..clear()
            ..add(XmlText(filled));
          ts.first.setAttribute('xml:space', 'preserve');
          for (final t in ts.skip(1)) {
            t.children.clear();
          }
        }
      }
      // Натиҷаи кӯҳнаи формулаҳо пок мешавад — Excel/WPS/LibreOffice онро аз нав ҳисоб мекунанд
      // (вагарна баъзе барномаҳо ҷамъи кӯҳнаро, масалан 0, нишон медиҳанд).
      for (final c in _all(doc, 'c').toList()) {
        if (_first(c, 'f') == null) continue;
        c.children.removeWhere((n) => n is XmlElement && n.name.local == 'v');
        if (c.getAttribute('t') == 'str' || c.getAttribute('t') == 'e') {
          c.removeAttribute('t');
        }
      }
      sheets.add((name, path, doc.toXmlString()));
    }
    return (shared, sheets);
  }

  /// Ҳангоми кушодан Excel/WPS ҳамаи формулаҳоро аз нав ҳисоб кунад.
  static String _recalcOnLoad(String workbookXml) {
    final doc = XmlDocument.parse(workbookXml);
    final root = doc.rootElement;
    final existing = root.childElements
        .where((e) => e.name.local == 'calcPr')
        .firstOrNull;
    if (existing != null) {
      existing.setAttribute('fullCalcOnLoad', '1');
    } else {
      final prefix = root.name.prefix;
      final calc = XmlElement(XmlName('calcPr', prefix), [
        XmlAttribute(XmlName('fullCalcOnLoad'), '1'),
      ]);
      // Ҷойи дуруст тибқи схема: пас аз definedNames ё sheets.
      final anchor =
          root.childElements
              .where((e) => e.name.local == 'definedNames')
              .firstOrNull ??
          root.childElements.where((e) => e.name.local == 'sheets').firstOrNull;
      if (anchor != null) {
        root.children.insert(root.children.indexOf(anchor) + 1, calc);
      } else {
        root.children.add(calc);
      }
    }
    return doc.toXmlString();
  }

  static Iterable<XmlElement> _all(XmlNode node, String local) =>
      node.descendants.whereType<XmlElement>().where(
        (e) =>
            e.name.local == local &&
            (e.name.namespaceUri == null || e.name.namespaceUri == _main),
      );

  static XmlElement? _first(XmlElement e, String local) =>
      e.childElements.where((c) => c.name.local == local).firstOrNull;

  /// Матни пурраи як sharedString (si/t ё si/r/t; матни фонетикӣ — не).
  static String _siText(XmlElement si) => si.childElements
      .expand(
        (c) => c.name.local == 't'
            ? [c]
            : c.name.local == 'r'
            ? c.childElements.where((t) => t.name.local == 't')
            : <XmlElement>[],
      )
      .map((t) => t.innerText)
      .join();

  static void _setSiText(XmlElement si, String text) {
    final direct = si.childElements.where((c) => c.name.local == 't').toList();
    final runs = si.childElements
        .where((c) => c.name.local == 'r')
        .expand((r) => r.childElements.where((t) => t.name.local == 't'))
        .toList();
    final targets = [...direct, ...runs];
    if (targets.isEmpty) return;
    targets.first.children
      ..clear()
      ..add(XmlText(text));
    targets.first.setAttribute('xml:space', 'preserve');
    for (final t in targets.skip(1)) {
      t.children.clear();
    }
  }

  /// Ячейка танҳо як {{…}} дорад (бе матни дигар).
  static final _onlyField = RegExp(r'^\s*\{\{\s*([^{}\n]{1,60}?)\s*\}\}\s*$');

  /// «B12» → (11, 1).
  static (int, int) _ref(String ref) {
    final m = RegExp(r'^([A-Z]{1,3})(\d+)$').firstMatch(ref);
    if (m == null) return (-1, -1);
    var col = 0;
    for (final ch in m.group(1)!.codeUnits) {
      col = col * 26 + ch - 64;
    }
    return (int.parse(m.group(2)!) - 1, col - 1);
  }

  /// «5», «4,5», «4.5» → «4.5»; дигар — null.
  static String? _asNumber(String text) {
    final t = text.trim().replaceAll(' ', '').replaceAll(',', '.');
    if (!RegExp(r'^-?\d+(\.\d+)?$').hasMatch(t)) return null;
    return t;
  }

  /// Рақами дароз аз Excel (0.30000000000000004) → кӯтоҳ.
  static String _number(String v) {
    final d = double.tryParse(v);
    if (d == null) return v;
    if (d == d.roundToDouble() && d.abs() < 1e15) return d.toInt().toString();
    return double.parse(d.toStringAsFixed(4)).toString();
  }
}
