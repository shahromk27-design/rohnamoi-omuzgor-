// lib/profile/my_info.dart
import 'dart:convert';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';

/// «Маълумоти ман» — маълумоти омӯзгор, ки як бор навишта мешавад ва
/// ҳуҷҷатҳоро (ифтихорнома, маълумотнома) худкор пур мекунад.
/// Дар ҳамин дастгоҳ нигоҳ дошта мешавад (баъдтар — дар Supabase).
class MyInfo {
  const MyInfo({
    this.fullName = '',
    this.position = '',
    this.subjects = '',
    this.classes = '',
    this.school = '',
    this.city = '',
    this.director = '',
    this.phone = '',
    this.photo,
  });

  final String fullName,
      position,
      subjects,
      classes,
      school,
      city,
      director,
      phone;

  /// Акси профил (PNG/JPG), то 2 МБ.
  final Uint8List? photo;

  static const maxPhotoBytes = 2 * 1024 * 1024;
  static const _key = 'my_info';
  static const _photoKey = 'my_photo';

  bool get isEmpty => fullName.trim().isEmpty && school.trim().isEmpty;

  /// Номи аввал барои салом: «Муҳаммад Каримов» → «Муҳаммад».
  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? '' : parts.first;
  }

  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    final a = parts[0].substring(0, 1);
    final b = parts.length > 1 ? parts[1].substring(0, 1) : '';
    return (a + b).toUpperCase();
  }

  MyInfo copyWith({
    String? fullName,
    String? position,
    String? subjects,
    String? classes,
    String? school,
    String? city,
    String? director,
    String? phone,
    Uint8List? photo,
    bool removePhoto = false,
  }) => MyInfo(
    fullName: fullName ?? this.fullName,
    position: position ?? this.position,
    subjects: subjects ?? this.subjects,
    classes: classes ?? this.classes,
    school: school ?? this.school,
    city: city ?? this.city,
    director: director ?? this.director,
    phone: phone ?? this.phone,
    photo: removePhoto ? null : (photo ?? this.photo),
  );

  Map<String, String> toJson() => {
    'fullName': fullName,
    'position': position,
    'subjects': subjects,
    'classes': classes,
    'school': school,
    'city': city,
    'director': director,
    'phone': phone,
  };

  static Future<MyInfo> load() async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> map = const {};
    try {
      map = jsonDecode(prefs.getString(_key) ?? '{}') as Map<String, dynamic>;
    } catch (_) {
      // Маълумоти вайроншуда — аз нав сар мекунем.
    }
    String s(String key) => (map[key] as String?) ?? '';
    Uint8List? photo;
    final encoded = prefs.getString(_photoKey);
    if (encoded != null && encoded.isNotEmpty) {
      try {
        photo = base64Decode(encoded);
      } catch (_) {}
    }
    return MyInfo(
      fullName: s('fullName'),
      position: s('position'),
      subjects: s('subjects'),
      classes: s('classes'),
      school: s('school'),
      city: s('city'),
      director: s('director'),
      phone: s('phone'),
      photo: photo,
    );
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(toJson()));
    if (photo == null) {
      await prefs.remove(_photoKey);
    } else {
      await prefs.setString(_photoKey, base64Encode(photo!));
    }
  }
}
