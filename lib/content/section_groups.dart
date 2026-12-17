// lib/content/section_groups.dart
import '../ui/app_theme.dart';

/// Гурӯҳҳои 37 бахш: (ном, ранг, рақамҳои бахш).
/// Ҳам «Намунаҳо» ва ҳам саҳифаи асосӣ аз ҳамин рӯйхат истифода мебаранд.
/// Бахши навро ба рӯйхати гурӯҳи лозимӣ илова кунед.
const sectionGroups = <(String, int, List<int>)>[
  ('Дарс ва нақшаҳо', 0, [7, 2, 1, 26]),
  ('Ҳисоботҳо', 1, [9, 19, 35, 14]),
  (
    'Ҳуҷҷатҳои расмӣ',
    2,
    [8, 13, 15, 16, 17, 20, 21, 22, 23, 24, 27, 28, 36, 4, 11],
  ),
  ('Таълим', 3, [33, 34, 25, 10, 18]),
  ('Кабинет ва техника', 4, [3, 5, 6, 30, 31, 32]),
  ('Тақвим ва хабарҳо', 5, [12, 29, 37]),
];

const groupTones = [
  Tones.blue,
  Tones.teal,
  Tones.amber,
  Tones.purple,
  Tones.coral,
  Tones.red,
];

/// Ранги гурӯҳи бахш (агар дар гурӯҳе набошад — зард).
Tone toneForSection(int id) {
  for (final g in sectionGroups) {
    if (g.$3.contains(id)) return groupTones[g.$2];
  }
  return Tones.amber;
}
