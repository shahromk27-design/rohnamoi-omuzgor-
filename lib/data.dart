// lib/data.dart
import 'dart:convert';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Section {
  const Section(this.id, this.title, this.description, this.kinds, this.fields);
  final int id;
  final String title, description;
  final List<String> kinds, fields;

  factory Section.fromJson(Map<String, dynamic> json) => Section(
    json['id'] as int,
    json['title'] as String,
    json['description'] as String,
    (json['kinds'] as List).cast<String>(),
    (json['fields'] as List).cast<String>(),
  );

  static Future<List<Section>> load() async {
    final entries =
        jsonDecode(await rootBundle.loadString('assets/catalog.json')) as List;
    return entries
        .map((entry) => Section.fromJson(entry as Map<String, dynamic>))
        .toList();
  }
}

class Record {
  const Record(
    this.id,
    this.section,
    this.title,
    this.kind,
    this.fields,
    this.updated,
  );
  final String id, title, kind, updated;
  final int section;
  final Map<String, String> fields;

  factory Record.create(
    int section,
    String title,
    String kind,
    Map<String, String> fields, {
    String? id,
  }) {
    final random = Random.secure();
    final key = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return Record(
      id ?? key,
      section,
      title,
      kind,
      fields,
      DateTime.now().toUtc().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'section': section,
    'title': title,
    'kind': kind,
    'fields': fields,
    'updated': updated,
  };
  factory Record.fromJson(Map<String, dynamic> json) => Record(
    json['id'] as String,
    json['section'] as int,
    json['title'] as String,
    json['kind'] as String,
    (json['fields'] as Map).cast<String, String>(),
    json['updated'] as String,
  );
  String asText() => [
    title,
    kind,
    for (final entry in fields.entries)
      if (entry.value.trim().isNotEmpty) '${entry.key}: ${entry.value}',
  ].join('\n\n');
}

class Workspace {
  Workspace(this._preferences, this.records);
  final SharedPreferences _preferences;
  List<Record> records;
  bool get light => _preferences.getBool('light') ?? false;
  String get endpoint => _preferences.getString('endpoint') ?? '';

  static Future<Workspace> open() async {
    final store = await SharedPreferences.getInstance();
    return Workspace(store, parse(store.getString('records') ?? '[]'));
  }

  static List<Record> parse(String text) {
    final data = jsonDecode(text) as List;
    final records = data
        .map((item) => Record.fromJson(item as Map<String, dynamic>))
        .toList();
    if (records.any(
          (r) =>
              r.section < 1 ||
              r.section > 37 ||
              r.title.isEmpty ||
              DateTime.tryParse(r.updated) == null,
        ) ||
        records.map((r) => r.id).toSet().length != records.length) {
      throw const FormatException('Файли нусхаи эҳтиётӣ нодуруст аст.');
    }
    return records;
  }

  Future<void> replace(List<Record> next) async {
    if (!await _preferences.setString(
      'records',
      jsonEncode(next.map((r) => r.toJson()).toList()),
    )) {
      throw StateError('Нигоҳдорӣ имкон надошт.');
    }
    records = next;
  }

  Future<void> save(Record record) =>
      replace([record, ...records.where((r) => r.id != record.id)]);
  Future<void> remove(Record record) =>
      replace(records.where((r) => r.id != record.id).toList());
  Future<void> theme(bool value) => _preferences.setBool('light', value);
  Future<void> server(String value) =>
      _preferences.setString('endpoint', value);
}

Uri whatsappLink(String phone, String message) {
  final digits = phone.trim().replaceAll(RegExp(r'[\s()+-]'), '');
  if (!RegExp(r'^[1-9]\d{7,14}$').hasMatch(digits)) {
    throw const FormatException(
      'Рақамро бо рамзи кишвар ворид кунед, масалан +992…',
    );
  }
  return Uri.https('wa.me', '/$digits', {'text': message});
}

Uri zoomLink(String input) {
  final number = input.replaceAll(RegExp(r'[ -]'), '');
  if (RegExp(r'^\d{9,11}$').hasMatch(number)) {
    return Uri.https('zoom.us', '/j/$number');
  }
  final uri = Uri.tryParse(input.trim());
  final host = uri?.host.toLowerCase() ?? '';
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      !(host == 'zoom.us' ||
          host.endsWith('.zoom.us') ||
          host == 'zoomgov.com' ||
          host.endsWith('.zoomgov.com'))) {
    throw const FormatException(
      'Рақами ҷаласа ё пайванди расмии Zoom-ро ворид кунед.',
    );
  }
  return uri;
}
