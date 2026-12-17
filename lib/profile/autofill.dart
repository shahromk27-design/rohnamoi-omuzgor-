// lib/profile/autofill.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../richdoc/fillable_docs.dart';
import 'my_info.dart';

/// Майдонҳое, ки аз «Маълумоти ман» худкор пур мешаванд.
/// Профил аз маълумоти кӯҳнаи ҳуҷҷат муҳимтар аст: агар мактаб ё директор
/// дар профил иваз шавад, ҳуҷҷатҳои нав маълумоти навро мегиранд.
Map<String, String> profileValues(MyInfo info) {
  String t(String s) => s.trim();
  final contact = [
    if (t(info.city).isNotEmpty) t(info.city),
    if (t(info.phone).isNotEmpty) 'тел. ${t(info.phone)}',
  ].join(' · ');
  return {
    if (t(info.school).isNotEmpty) 'maktab': t(info.school),
    if (t(info.city).isNotEmpty) 'joy': t(info.city),
    if (t(info.director).isNotEmpty) 'rohbar': t(info.director),
    if (contact.isNotEmpty) 'suroga': contact,
  };
}

/// Қиматҳои аввалаи ҳуҷҷат: пешфарз → маълумоти охирини ҳамин ҳуҷҷат → профил → санаи имрӯз.
Future<Map<String, String>> fillValues(FillableDoc doc) async {
  final values = <String, String>{for (final f in doc.fields) f.key: f.initial};
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString('fill_${doc.id}');
  if (saved != null) {
    try {
      for (final e in (jsonDecode(saved) as Map).entries) {
        final value = '${e.value}';
        if (values.containsKey(e.key) && value.trim().isNotEmpty) {
          values['${e.key}'] = value;
        }
      }
    } catch (_) {
      // Маълумоти вайроншуда — сарфи назар.
    }
  }
  final info = await MyInfo.load();
  for (final e in profileValues(info).entries) {
    if (values.containsKey(e.key)) values[e.key] = e.value;
  }
  if (values.containsKey('sana')) values['sana'] = today();
  return values;
}
