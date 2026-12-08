// lib/office.dart
import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:xml/xml.dart';
import 'data.dart';

const _types = 'http://schemas.openxmlformats.org/package/2006/content-types';
const _rels = 'http://schemas.openxmlformats.org/package/2006/relationships';
const _office =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _word = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main';
const _sheet = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';

String _escape(String value) => value
    .replaceAll(RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f]'), '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');

Uint8List _zip(Map<String, String> parts) {
  final archive = Archive();
  for (final entry in parts.entries) {
    final bytes = utf8.encode(entry.value);
    archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
  }
  return ZipEncoder().encodeBytes(archive);
}

String _contentTypes(Map<String, String> overrides) =>
    '<Types xmlns="$_types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/>${overrides.entries.map((e) => '<Override PartName="/${e.key}" ContentType="${e.value}"/>').join()}</Types>';

String _relationship(String target, String type) =>
    '<Relationships xmlns="$_rels"><Relationship Id="rId1" Type="$_office/$type" Target="$target"/></Relationships>';

Uint8List wordFile(String text) => _zip({
  '[Content_Types].xml': _contentTypes({
    'word/document.xml':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml',
  }),
  '_rels/.rels': _relationship('word/document.xml', 'officeDocument'),
  'word/document.xml':
      '<w:document xmlns:w="$_word"><w:body>${text.split('\n').map((line) => '<w:p><w:r><w:t xml:space="preserve">${_escape(line)}</w:t></w:r></w:p>').join()}</w:body></w:document>',
});

String _column(int zeroBased) {
  var letters = '';
  var n = zeroBased + 1;
  while (n > 0) {
    n -= 1;
    letters = String.fromCharCode(65 + n % 26) + letters;
    n ~/= 26;
  }
  return letters;
}

Uint8List sheetFile(List<List<String>> rows, {String name = 'Ҳисобот'}) {
  final sheetRows = [
    for (final (i, row) in rows.indexed)
      '<row r="${i + 1}">${[for (final (j, value) in row.indexed) _cell('${_column(j)}${i + 1}', value)].join()}</row>',
  ].join();
  return _zip({
    '[Content_Types].xml': _contentTypes({
      'xl/workbook.xml':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml',
      'xl/worksheets/sheet1.xml':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml',
    }),
    '_rels/.rels': _relationship('xl/workbook.xml', 'officeDocument'),
    'xl/_rels/workbook.xml.rels': _relationship(
      'worksheets/sheet1.xml',
      'worksheet',
    ),
    'xl/workbook.xml':
        '<workbook xmlns="$_sheet" xmlns:r="$_office"><sheets><sheet name="${_escape(name)}" sheetId="1" r:id="rId1"/></sheets><calcPr fullCalcOnLoad="1"/></workbook>',
    'xl/worksheets/sheet1.xml':
        '<worksheet xmlns="$_sheet"><sheetData>$sheetRows</sheetData></worksheet>',
  });
}

/// Формулаҳои бехатар: танҳо ҳарфҳои лотинии калон, рақам ва амалҳои ҳисобӣ.
final _formula = RegExp(r'^=[A-Z0-9+\-*/().,:<>= ]{1,300}$');

String _cell(String ref, String value) {
  if (value.isEmpty) return '';
  if (_formula.hasMatch(value)) {
    return '<c r="$ref"><f>${_escape(value.substring(1))}</f></c>';
  }
  if (RegExp(r'^-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?$').hasMatch(value)) {
    return '<c r="$ref"><v>$value</v></c>';
  }
  return '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">${_escape(value)}</t></is></c>';
}

Iterable<XmlElement> _elements(XmlNode node, String local) => node.descendants
    .whereType<XmlElement>()
    .where((e) => e.name.local == local);

String importOffice(Uint8List bytes, String extension) {
  if (bytes.length > 8 * 1024 * 1024) {
    throw const FormatException('Файл аз 8 МБ зиёд аст.');
  }
  final archive = ZipDecoder().decodeBytes(bytes, verify: true);
  XmlDocument? part(String name) {
    final entry = archive.findFile(name);
    if (entry == null) return null;
    if (entry.size > 8 * 1024 * 1024) {
      throw const FormatException('Андозаи қисми файл зиёд аст.');
    }
    return XmlDocument.parse(utf8.decode(entry.content));
  }

  if (extension == 'docx') {
    return _elements(
      part('word/document.xml')!,
      'p',
    ).map((e) => _elements(e, 't').map((n) => n.innerText).join()).join('\n');
  }
  final shared = part('xl/sharedStrings.xml');
  final strings = shared == null
      ? <String>[]
      : _elements(
          shared,
          'si',
        ).map((e) => _elements(e, 't').map((n) => n.innerText).join()).toList();
  final rows = _elements(part('xl/worksheets/sheet1.xml')!, 'row');
  final output = <String>[];
  for (final row in rows.take(1000)) {
    final cells = <String>[];
    for (final cell in _elements(row, 'c').take(100)) {
      final ref = cell.getAttribute('r') ?? '';
      final letters = RegExp(r'^[A-Z]+').firstMatch(ref)?.group(0) ?? '';
      var column = 0;
      for (final letter in letters.codeUnits) {
        column = column * 26 + letter - 64;
        if (column > 100) break;
      }
      if (column > 100) continue;
      while (cells.length < column - 1) {
        cells.add('');
      }
      final value = _elements(cell, 'v').firstOrNull?.innerText ?? '';
      final type = cell.getAttribute('t');
      final formula = _elements(cell, 'f').firstOrNull?.innerText;
      final index = int.tryParse(value);
      final text =
          formula != null &&
              RegExp(
                r'^SUM\([A-Z]{1,3}[1-9][0-9]*:[A-Z]{1,3}[1-9][0-9]*\)$',
              ).hasMatch(formula)
          ? '=$formula'
          : type == 'inlineStr'
          ? _elements(cell, 't').map((e) => e.innerText).join()
          : type == 's' && index != null && index >= 0 && index < strings.length
          ? strings[index]
          : value;
      cells.add(text.replaceAll(RegExp(r'[\t\r\n]'), ' '));
    }
    output.add(cells.join('\t'));
  }
  return output.join('\n');
}

Uint8List exportRecord(Record record, String extension) {
  if (extension == 'docx') {
    return wordFile(
      record.section == 37 ? record.fields['Матн'] ?? '' : record.asText(),
    );
  }
  if (record.section == 37) {
    return sheetFile(
      (record.fields['Матн'] ?? '')
          .split('\n')
          .map((line) => line.split('\t'))
          .toList(),
    );
  }
  final rows = [
    [record.title],
    ['Майдон', 'Арзиш'],
    ...record.fields.entries.map((entry) => [entry.key, entry.value]),
  ];
  if (record.section == 19) {
    final count = rows.length;
    rows.add(['Ҷамъ', '=SUM(B3:B$count)']);
  }
  return sheetFile(rows);
}

Future<Uint8List> pdfFile(
  String title,
  String text, [
  PdfPageFormat format = PdfPageFormat.a4,
]) async {
  final font = pw.Font.ttf(await rootBundle.load('assets/tajik.ttf'));
  final document = pw.Document(
    title: title,
    theme: pw.ThemeData.withFont(base: font, bold: font),
  );
  final chunks = text.split('\n').expand((line) {
    final chars = line.runes.toList();
    if (chars.isEmpty) return [''];
    return [
      for (var i = 0; i < chars.length; i += 350)
        String.fromCharCodes(chars.skip(i).take(350)),
    ];
  });
  document.addPage(
    pw.MultiPage(
      pageFormat: format,
      maxPages: 150,
      build: (context) => [
        pw.Text(title, style: pw.TextStyle(fontSize: 20)),
        pw.SizedBox(height: 14),
        for (final line in chunks)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.Text(line, style: pw.TextStyle(fontSize: 10)),
          ),
      ],
    ),
  );
  return document.save();
}

String safeName(String title) =>
    title.replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_').trim();

Future<void> saveBytes(String filename, Uint8List bytes) async {
  await FilePicker.platform.saveFile(
    fileName: filename,
    bytes: bytes,
    dialogTitle: 'Нигоҳ доштани файл',
  );
}

Future<void> printRecord(Record record) => Printing.layoutPdf(
  name: '${safeName(record.title)}.pdf',
  onLayout: (format) => pdfFile(record.title, record.asText(), format),
);
