// lib/learning/quiz_bank.dart
import 'quiz_informatics.dart';
import 'quiz_informatics_extra.dart';
import 'quiz_informatics_more.dart';
import 'quiz_languages.dart';
import 'quiz_math.dart';
import 'quiz_sciences.dart';
import 'quiz_social.dart';
import 'quiz_types.dart';

export 'quiz_types.dart';

/// Ҳамаи тестҳо: фан → синф → саволҳо.
final Map<String, Map<int, List<Question>>> quizBank = {
  'Технологияи иттилоотӣ': {
    for (final grade in informaticsQuiz.keys)
      grade: [
        ...informaticsQuiz[grade]!,
        ...?informaticsExtra[grade],
        ...?informaticsMore[grade],
      ],
  },
  'Математика': mathQuiz,
  'Забони тоҷикӣ': tajikQuiz,
  'Забони англисӣ': englishQuiz,
  'Физика': physicsQuiz,
  'Химия': chemistryQuiz,
  'Биология': biologyQuiz,
  'География': geographyQuiz,
  'Таърихи халқи тоҷик': historyQuiz,
};

/// Шумораи умумии саволҳо дар бонк.
int get questionCount => quizBank.values
    .expand((grades) => grades.values)
    .fold(0, (sum, list) => sum + list.length);
