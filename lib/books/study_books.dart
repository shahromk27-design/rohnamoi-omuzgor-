// lib/books/study_books.dart
import 'package:flutter/services.dart' show rootBundle;
import '../open_in_office.dart';

/// Китобҳои омӯзишии дохили барнома (assets): забонҳо ва зеҳни сунъӣ.
/// Бе интернет кор мекунанд.
class StudyBook {
  const StudyBook(this.asset, this.fileName);
  final String asset, fileName;

  static const russian = StudyBook(
    'assets/kitob_zaboni_rusi.pdf',
    'Забони русӣ — аз сифр.pdf',
  );
  static const english = StudyBook(
    'assets/kitob_zaboni_anglisi.pdf',
    'Забони англисӣ — аз сифр.pdf',
  );
  static const chinese = StudyBook(
    'assets/kitob_zaboni_chini.pdf',
    'Забони чинӣ — аз сифр.pdf',
  );
  static const ai = StudyBook(
    'assets/kitob_zehni_sunii.pdf',
    'Зеҳни сунъӣ — аз сифр.pdf',
  );

  /// PDF-ро дар барномаи компютер мекушояд (дар телефон — нигоҳ медорад).
  Future<void> open() async {
    final data = await rootBundle.load(asset);
    await openInOffice(fileName, data.buffer.asUint8List());
  }
}
