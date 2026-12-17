// lib/content/template_catalog.dart
import '../data.dart';
import 'section_groups.dart';
import 'templates.dart';

/// Бахшҳое, ки намуна нестанд, балки асбобанд (дар «Намунаҳо» дар поён меоянд):
/// тақвим, китобҳо, тестҳо, Python, нақшаи синфхона, муҳаррири Word/Excel.
const toolSectionIds = [33, 25, 34, 12, 32, 37];

/// Як намуна: бахш + навъ + матни тайёри майдонҳо.
class TemplateItem {
  const TemplateItem(this.section, this.kind, this.fields);
  final Section section;
  final String kind;
  final Map<String, String> fields;

  /// Калиди устувор барои дӯстдошта: «27|Фармон».
  String get key => '${section.id}|$kind';

  /// Оё матни тайёр дорад (на танҳо майдонҳои холӣ).
  bool get ready => fields.values.any((v) => v.trim().isNotEmpty);

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    bool has(String text) => text.toLowerCase().contains(q);
    return has(kind) ||
        has(section.title) ||
        section.id.toString() == q ||
        fields.values.any(has);
  }
}

/// Ҳамаи намунаҳо аз рӯи тартиби гурӯҳҳо.
/// Барои ҳар бахш (ғайр аз асбобҳо) ҳар навъ як намуна мешавад.
List<TemplateItem> buildTemplates(List<Section> sections) {
  final byId = {for (final s in sections) s.id: s};
  final ordered = <Section>[
    for (final g in sectionGroups)
      for (final id in g.$3)
        if (byId[id] case final s?) s,
  ];
  for (final s in sections) {
    if (!ordered.contains(s)) ordered.add(s);
  }
  return [
    for (final s in ordered)
      if (!toolSectionIds.contains(s.id))
        for (final kind in s.kinds)
          TemplateItem(s, kind, templateFor(s.id, kind)),
  ];
}

/// Рақами гурӯҳи бахш дар sectionGroups (ё -1).
int groupOf(int sectionId) {
  for (final (i, g) in sectionGroups.indexed) {
    if (g.$3.contains(sectionId)) return i;
  }
  return -1;
}
