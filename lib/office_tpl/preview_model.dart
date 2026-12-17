// lib/office_tpl/preview_model.dart

/// Модели пешнамоиш — аз файли Word/Excel хонда мешавад ва дар барнома кашида мешавад.
/// Файли аслӣ дигар намешавад; ин танҳо барои дидан аст.
library;


class PreviewRun {
  const PreviewRun(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.color,
    this.size,
  });
  final String text;
  final bool bold, italic, underline;

  /// Ранг 0xRRGGBB ё null (пешфарз).
  final int? color;

  /// Андоза бо пункт (pt) ё null.
  final double? size;
}

enum PreviewAlign { left, center, right, justify }

sealed class PreviewBlock {
  const PreviewBlock();
}

class PreviewPara extends PreviewBlock {
  const PreviewPara(this.runs, {this.align = PreviewAlign.left, this.fill});
  final List<PreviewRun> runs;
  final PreviewAlign align;
  final int? fill;
  bool get isEmpty => runs.every((r) => r.text.trim().isEmpty);
}

class PreviewTable extends PreviewBlock {
  const PreviewTable(this.rows);

  /// Сатрҳо → ячейкаҳо → сархатҳо.
  final List<List<List<PreviewPara>>> rows;
}

/// Як варақи Excel: ном ва ҷадвали матнҳо (ҳар ячейка — матни намоишӣ).
class PreviewSheet {
  const PreviewSheet(this.name, this.cells, {this.formulas = const {}});
  final String name;
  final List<List<String>> cells;

  /// Ячейкаҳое, ки формула доранд: (сатр, сутун).
  final Set<(int, int)> formulas;
}
