// lib/office_tpl/placeholders.dart

/// Ҷойҳои пуркунӣ дар намунаҳои Word/Excel:
///  • {{Ному насаб}} — майдони номдор (як ном дар чанд ҷо — як майдон);
///  • ___ (3 ва зиёда хати поён) — «Ҷойи холӣ 1», «Ҷойи холӣ 2» … бо тартиб.
final placeholderPattern = RegExp(r'\{\{\s*([^{}\n]{1,60}?)\s*\}\}|_{3,}');

const blankPrefix = 'Ҷойи холӣ';

/// Шумораи ҷойҳои холии «___» — дар тамоми ҳуҷҷат бо як тартиб ҳисоб мешавад
/// (ҳам ҳангоми ёфтан, ҳам ҳангоми пур кардан).
class BlankCounter {
  int value = 0;
  String next() => '$blankPrefix ${++value}';
}

/// Номи майдон барои мувофиқат: «{{Ному насаб}}» → «Ному насаб».
String? fieldName(Match m, BlankCounter blanks) {
  final named = m.group(1);
  if (named != null) return named.trim();
  return blanks.next();
}

/// Ҳамаи майдонҳои матн (бо тартиб) — ба [into] илова мекунад (бе такрор).
void collectFields(String text, BlankCounter blanks, List<String> into) {
  for (final m in placeholderPattern.allMatches(text)) {
    final name = fieldName(m, blanks)!;
    if (!into.contains(name)) into.add(name);
  }
}

/// Матнро бо қиматҳо иваз мекунад. Агар қимат холӣ бошад — ҷойи пуркунӣ мемонад
/// (то дар Word ҳам намоён бошад, ки пур нашудааст).
String fillText(String text, Map<String, String> values, BlankCounter blanks) =>
    text.replaceAllMapped(placeholderPattern, (m) {
      final name = fieldName(m, blanks)!;
      final value = (values[name] ?? '').trim();
      return value.isEmpty ? m.group(0)! : value;
    });

/// Оё матн ҷойи пуркунӣ дорад.
bool hasPlaceholder(String text) => placeholderPattern.hasMatch(text);
