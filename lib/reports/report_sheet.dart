// lib/reports/report_sheet.dart
import 'dart:typed_data';
import '../data.dart';
import '../office.dart';

/// Маълумотномаҳои семоҳа, шашмоҳа ва солона (бахши №9).
///
/// Ҷадвали Excel барои синфҳои 1–11 сохта мешавад. Омӯзгор фақат рақамҳоро
/// ворид мекунад, ҳисобҳо (шумора дар охири давра, сифати дониш, азхудкунӣ
/// ва ҷамъ) бо формула худкор иҷро мешаванд.
const reportHeaders = [
  '№',
  'Синф',
  'Дар аввали давра',
  'Омад',
  'Рафт',
  'Дар охири давра',
  'Бо «5»',
  'Бо «4» ва «5»',
  'Бо «3»',
  'Бо «2»',
  'Аттестатсия нашуд',
  'Сифати дониш, %',
  'Азхудкунӣ, %',
  'Ғоиб (соат)',
];

/// Номи давра аз рӯи навъи сабт.
String periodTitle(String kind) => switch (kind) {
  'Семоҳа' => 'МАЪЛУМОТНОМАИ СЕМОҲА',
  'Шашмоҳа' => 'МАЪЛУМОТНОМАИ НИМСОЛА',
  _ => 'МАЪЛУМОТНОМАИ СОЛОНА',
};

const _firstRow = 6;
const _classes = 11;

List<String> _classRow(int index) {
  final r = _firstRow + index;
  return [
    '${index + 1}',
    '${index + 1}',
    '',
    '',
    '',
    '=C$r+D$r-E$r',
    '',
    '',
    '',
    '',
    '',
    '=IF(F$r>0,ROUND((G$r+H$r)/F$r*100,1),0)',
    '=IF(F$r>0,ROUND((F$r-J$r-K$r)/F$r*100,1),0)',
    '',
  ];
}

List<String> _totalRow() {
  const a = _firstRow;
  const b = _firstRow + _classes - 1;
  const t = b + 1;
  String sum(String c) => '=SUM($c$a:$c$b)';
  return [
    '',
    'Ҳамагӣ',
    sum('C'),
    sum('D'),
    sum('E'),
    sum('F'),
    sum('G'),
    sum('H'),
    sum('I'),
    sum('J'),
    sum('K'),
    '=IF(F$t>0,ROUND((G$t+H$t)/F$t*100,1),0)',
    '=IF(F$t>0,ROUND((F$t-J$t-K$t)/F$t*100,1),0)',
    sum('N'),
  ];
}

/// Файли Excel-и маълумотнома бо формулаҳо.
Uint8List reportWorkbook(Record record) {
  String field(String key) => record.fields[key]?.trim() ?? '';
  final rows = <List<String>>[
    ['${periodTitle(record.kind)} ${field('Давра')}'.trim()],
    ['Муассиса:', field('Муассиса')],
    ['Соли таҳсил:', field('Соли таҳсил')],
    [
      'Рақамҳоро дар сутунҳои C, D, E, G–K ва N ворид кунед. Дигар ҳисобҳо худкор мешаванд.',
    ],
    reportHeaders,
    for (var i = 0; i < _classes; i++) _classRow(i),
    _totalRow(),
    [],
    ['Натиҷаҳо:', field('Натиҷаҳо')],
    ['Хулоса:', field('Хулоса')],
    [],
    ['Директори муассиса: ____________________'],
    ['Муовини директор оид ба таълим: ____________________'],
    ['Сана: ____________________'],
  ];
  return sheetFile(rows, name: record.kind);
}

/// Матни маълумотнома барои Word ва PDF.
String reportText(Record record) {
  String field(String key) {
    final value = record.fields[key]?.trim() ?? '';
    return value.isEmpty ? '____________________' : value;
  }

  return [
    periodTitle(record.kind),
    'дар бораи натиҷаҳои таълим ва тарбия',
    '',
    'Муассиса: ${field('Муассиса')}',
    'Соли таҳсил: ${field('Соли таҳсил')}',
    'Давра: ${field('Давра')}',
    '',
    '1. Шумораи умумии хонандагон: ${field('Шумораи хонандагон')}',
    '2. Шумораи иштироккунандагон: ${field('Шумораи иштироккунандагон')}',
    '3. Натиҷаҳои таълим:',
    field('Натиҷаҳо'),
    '',
    '4. Хулоса ва пешниҳодҳо:',
    field('Хулоса'),
    '',
    'Ҷадвали муфассал аз рӯи синфҳо дар файли Excel-и ҳамин маълумотнома оварда шудааст.',
    '',
    'Директори муассиса: ____________________',
    'Муовини директор оид ба таълим: ____________________',
    'Сана: ____________________',
  ].join('\n');
}
