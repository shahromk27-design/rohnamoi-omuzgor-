// lib/open_in_office.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'office.dart';

/// Файлро дар барномаи офисии компютер (Word ё WPS Office) мекушояд.
///
/// Windows / macOS / Linux: файл дар ҷузвдони муваққатӣ навишта шуда,
/// бо барномае кушода мешавад, ки дар система барои .docx интихоб шудааст.
/// Веб ва телефон: файл боргирӣ мешавад (омӯзгор худаш мекушояд).
///
/// Натиҷа: true — дар барнома кушода шуд, false — танҳо боргирӣ шуд.
Future<bool> openInOffice(String filename, Uint8List bytes) async {
  final desktop =
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
  if (!desktop) {
    await saveBytes(filename, bytes);
    return false;
  }
  final folder = Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}rohnamoi',
  );
  await folder.create(recursive: true);
  // Вақт дар ном — то файли қаблан кушодашуда (ки Word онро банд кардааст) халал нарасонад.
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final file = File(
    '${folder.path}${Platform.pathSeparator}${stamp}_$filename',
  );
  await file.writeAsBytes(bytes, flush: true);
  final opened = await launchUrl(Uri.file(file.path));
  if (!opened) {
    throw const FormatException(
      'Барномаи Word ё WPS Office ёфт нашуд. Файлро бо «Боргирӣ» нигоҳ доред.',
    );
  }
  return true;
}
