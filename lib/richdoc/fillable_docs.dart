// lib/richdoc/fillable_docs.dart
import 'package:flutter/material.dart';
import 'rich_doc.dart';

/// Як майдони пуркунӣ дар барнома.
class FillField {
  const FillField(
    this.key,
    this.label, {
    this.hint = '',
    this.initial = '',
    this.multiline = false,
  });
  final String key, label, hint, initial;
  final bool multiline;
}

/// Ҳуҷҷате, ки дар дохили барнома пур мешавад ва ба Word айнан мегузарад.
/// Барои илова кардани ҳуҷҷати нав — як FillableDoc-и нав ба [fillableDocs] илова кунед.
class FillableDoc {
  const FillableDoc({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.fields,
    required this.build,
  });
  final String id, title, subtitle;
  final IconData icon;
  final int color;
  final List<FillField> fields;
  final RichDoc Function(Map<String, String> v) build;
}

/// Агар майдон холӣ бошад — хати холӣ, то дар Word ҷояш намоён бошад.
String _v(
  Map<String, String> v,
  String key, [
  String blank = '____________________',
]) {
  final text = (v[key] ?? '').trim();
  return text.isEmpty ? blank : text;
}

String today() {
  final d = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year}';
}

final fillableDocs = <FillableDoc>[
  FillableDoc(
    id: 'iftikhornoma',
    title: 'Ифтихорнома',
    subtitle: 'Барои хонанда ё омӯзгор, бо ҳошияи тиллоӣ',
    icon: Icons.workspace_premium_rounded,
    color: DocColors.red,
    fields: [
      const FillField(
        'maktab',
        'Номи муассиса',
        hint: 'МТМУ №5-и ноҳияи Рӯдакӣ',
      ),
      const FillField('ba_kas', 'Ба кӣ (ному насаб)', hint: 'Каримов Алишер'),
      const FillField('sinf', 'Синф ё вазифа', hint: 'хонандаи синфи 9 «А»'),
      const FillField(
        'baroi',
        'Барои чӣ',
        multiline: true,
        initial:
            'барои муваффақиятҳои аъло дар таҳсил, рафтори намунавӣ ва иштироки фаъол дар ҳаёти ҷамъиятии мактаб',
      ),
      const FillField(
        'rohbar_vazifa',
        'Вазифаи имзокунанда',
        initial: 'Директори мактаб',
      ),
      const FillField('rohbar', 'Ному насаби имзокунанда', hint: 'Раҳимов Н.'),
      const FillField('joy', 'Шаҳр / ноҳия', hint: 'ш. Душанбе'),
      FillField('sana', 'Сана', initial: today()),
    ],
    build: (v) => RichDoc(border: const DocBorder(DocColors.gold), [
      const DocPara(
        [
          DocRun(
            'ҶУМҲУРИИ ТОҶИКИСТОН',
            size: 12,
            bold: true,
            color: DocColors.navy,
          ),
        ],
        align: DocAlign.center,
        before: 6,
        after: 2,
      ),
      DocPara(
        [DocRun(_v(v, 'maktab'), size: 13, color: DocColors.navy)],
        align: DocAlign.center,
        after: 40,
      ),
      const DocPara(
        [DocRun('ИФТИХОРНОМА', size: 46, bold: true, color: DocColors.red)],
        align: DocAlign.center,
        after: 2,
      ),
      const DocPara(
        [DocRun('★  ★  ★', size: 16, color: DocColors.gold)],
        align: DocAlign.center,
        after: 36,
      ),
      const DocPara(
        [
          DocRun(
            'Бо ифтихор супорида мешавад ба',
            size: 15,
            italic: true,
            color: DocColors.grey,
          ),
        ],
        align: DocAlign.center,
        after: 12,
      ),
      DocPara(
        [DocRun(_v(v, 'ba_kas'), size: 28, bold: true, color: DocColors.navy)],
        align: DocAlign.center,
        after: 6,
      ),
      if ((v['sinf'] ?? '').trim().isNotEmpty)
        DocPara(
          [
            DocRun(
              v['sinf']!.trim(),
              size: 14,
              italic: true,
              color: DocColors.grey,
            ),
          ],
          align: DocAlign.center,
          after: 20,
        ),
      DocPara(
        [DocRun(_v(v, 'baroi'), size: 15, color: DocColors.black)],
        align: DocAlign.center,
        before: 8,
        after: 90,
      ),
      DocSign(
        DocRun(
          _v(v, 'rohbar_vazifa', '__________'),
          size: 13,
          bold: true,
          color: DocColors.navy,
        ),
        DocRun(
          '____________  ${_v(v, 'rohbar', '__________')}',
          size: 13,
          bold: true,
          color: DocColors.navy,
        ),
        after: 4,
      ),
      DocPara([
        DocRun('Ҷ.М.', size: 11, italic: true, color: DocColors.grey),
      ], after: 24),
      DocPara([
        DocRun(
          '${_v(v, 'joy', '__________')}, ${_v(v, 'sana', '__________')}',
          size: 12,
          color: DocColors.grey,
        ),
      ], align: DocAlign.center),
    ]),
  ),
  FillableDoc(
    id: 'malumotnoma',
    title: 'Маълумотнома',
    subtitle: 'Аз ҷойи таҳсил ё кор, бо сарлавҳаи кабуд',
    icon: Icons.description_rounded,
    color: DocColors.navy,
    fields: [
      const FillField(
        'maktab',
        'Номи муассиса',
        hint: 'МТМУ №5-и ноҳияи Рӯдакӣ',
      ),
      const FillField(
        'suroga',
        'Суроға ва телефон',
        hint: 'ш. Душанбе, кӯчаи Рӯдакӣ 10 · тел. 900 00 00 00',
      ),
      const FillField('raqam', 'Рақами маълумотнома', hint: '15'),
      FillField('sana', 'Сана', initial: today()),
      const FillField(
        'ba_kas',
        'Ному насаб',
        hint: 'Каримов Алишер Ҷамшедович',
      ),
      const FillField('sol', 'Соли таваллуд', hint: '2011'),
      const FillField(
        'mavqe',
        'Мазмун (ӯ чӣ кор мекунад)',
        multiline: true,
        initial:
            'дар ҳақиқат дар синфи ___ «___»-и ҳамин муассиса таҳсил мекунад',
      ),
      const FillField('baroi', 'Барои пешниҳод ба', hint: 'ҷойи талаб'),
      const FillField(
        'rohbar_vazifa',
        'Вазифаи имзокунанда',
        initial: 'Директори мактаб',
      ),
      const FillField('rohbar', 'Ному насаби имзокунанда', hint: 'Раҳимов Н.'),
    ],
    build: (v) => RichDoc([
      DocPara(
        [DocRun(_v(v, 'maktab'), size: 14, bold: true, color: DocColors.white)],
        align: DocAlign.center,
        after: 4,
        fill: DocColors.navy,
      ),
      DocPara(
        [DocRun(_v(v, 'suroga', ''), size: 10, color: DocColors.grey)],
        align: DocAlign.center,
        after: 36,
      ),
      const DocPara(
        [DocRun('МАЪЛУМОТНОМА', size: 26, bold: true, color: DocColors.navy)],
        align: DocAlign.center,
        after: 2,
      ),
      DocPara(
        [
          DocRun(
            '№ ${_v(v, 'raqam', '____')}   аз ${_v(v, 'sana', '__________')}',
            size: 12,
            color: DocColors.grey,
          ),
        ],
        align: DocAlign.center,
        after: 30,
      ),
      DocPara(
        [
          const DocRun('Ин маълумотнома ба '),
          DocRun(_v(v, 'ba_kas'), bold: true, color: DocColors.navy),
          const DocRun(', соли таваллуд '),
          DocRun(_v(v, 'sol', '______'), bold: true, color: DocColors.navy),
          DocRun(' дода мешавад дар бораи он, ки ӯ ${_v(v, 'mavqe')}.'),
        ],
        align: DocAlign.justify,
        after: 14,
      ),
      DocPara(
        [
          const DocRun('Маълумотнома барои пешниҳод ба '),
          DocRun(_v(v, 'baroi'), bold: true, color: DocColors.navy),
          const DocRun(' дода шуд.'),
        ],
        align: DocAlign.justify,
        after: 80,
      ),
      DocSign(
        DocRun(
          _v(v, 'rohbar_vazifa', '__________'),
          size: 13,
          bold: true,
          color: DocColors.navy,
        ),
        DocRun(
          '____________  ${_v(v, 'rohbar', '__________')}',
          size: 13,
          bold: true,
          color: DocColors.navy,
        ),
        after: 4,
      ),
      const DocPara([
        DocRun('Ҷ.М.', size: 11, italic: true, color: DocColors.grey),
      ]),
    ]),
  ),
];
