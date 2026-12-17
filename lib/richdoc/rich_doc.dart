// lib/richdoc/rich_doc.dart

/// Модели ягонаи ҳуҷҷат. Аз як модел ҳам пешнамоиш дар барнома (doc_view.dart)
/// ва ҳам файли Word (docx_writer.dart) сохта мешавад — бо ҳамон ранг,
/// андозаи ҳарф, ғафсӣ, ҷойгиршавӣ ва ҳошия. Ҳамаи андозаҳо бо пункт (pt).
library;


/// Ҳуруфи ҳуҷҷат — дар Word ва дар пешнамоиш як хел.
const docFont = 'Times New Roman';

/// Андозаи варақи A4 (pt) ва ҳошияи матн (2 см).
const pageWidth = 595.3;
const pageHeight = 841.9;
const pageMargin = 56.7;

/// Рангҳои ҳуҷҷат (0xRRGGBB).
class DocColors {
  static const navy = 0x0C447C;
  static const gold = 0xB8860B;
  static const red = 0xA32D2D;
  static const grey = 0x555555;
  static const black = 0x1A1A1A;
  static const white = 0xFFFFFF;
}

enum DocAlign { left, center, right, justify }

/// Пораи матн бо услуби худ.
class DocRun {
  const DocRun(
    this.text, {
    this.size = 14,
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.color = DocColors.black,
  });
  final String text;
  final double size;
  final bool bold, italic, underline;
  final int color;
}

sealed class DocBlock {
  const DocBlock();
}

/// Сархат (абзац).
class DocPara extends DocBlock {
  const DocPara(
    this.runs, {
    this.align = DocAlign.left,
    this.before = 0,
    this.after = 6,
    this.fill,
  });
  final List<DocRun> runs;
  final DocAlign align;

  /// Фосила пеш ва пас аз сархат (pt).
  final double before, after;

  /// Ранги заминаи сархат (масалан, тасмаи кабуд дар сарлавҳа).
  final int? fill;
}

/// Сатри имзо: матн дар чап ва матн дар рост дар як сатр.
class DocSign extends DocBlock {
  const DocSign(this.left, this.right, {this.before = 0, this.after = 6});
  final DocRun left, right;
  final double before, after;
}

/// Ҳошияи ороишии варақ (дугона: борик + ғафс).
class DocBorder {
  const DocBorder(this.color, {this.inset = 24});
  final int color;

  /// Фосила аз канори варақ (pt).
  final double inset;
}

class RichDoc {
  const RichDoc(this.blocks, {this.border});
  final List<DocBlock> blocks;
  final DocBorder? border;
}
