// lib/office_tpl/template_store.dart
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:shared_preferences/shared_preferences.dart';
import 'docx_template.dart';
import 'xlsx_template.dart';

enum TplKind { docx, xlsx }

/// Намунаи боршуда (файли Word/Excel-и admin ё ёрдамчӣ).
/// Ҳоло дар ҳамин дастгоҳ нигоҳ дошта мешавад; бо Supabase — барои ҳамаи омӯзгорон.
class UploadedTemplate {
  const UploadedTemplate({
    required this.id,
    required this.title,
    required this.group,
    required this.fileName,
    required this.kind,
    required this.created,
    required this.fields,
    required this.size,
  });
  final String id, title, fileName;

  /// Индекси гурӯҳ дар sectionGroups (ё -1 — «Дигар»).
  final int group;
  final TplKind kind;
  final DateTime created;
  final List<String> fields;
  final int size;

  String get extension => kind == TplKind.docx ? 'docx' : 'xlsx';

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'group': group,
    'fileName': fileName,
    'kind': kind.name,
    'created': created.toIso8601String(),
    'fields': fields,
    'size': size,
  };

  factory UploadedTemplate.fromJson(Map<String, dynamic> j) => UploadedTemplate(
    id: j['id'] as String,
    title: j['title'] as String,
    group: (j['group'] as num?)?.toInt() ?? -1,
    fileName: j['fileName'] as String? ?? 'namuna',
    kind: j['kind'] == 'xlsx' ? TplKind.xlsx : TplKind.docx,
    created: DateTime.tryParse(j['created'] as String? ?? '') ?? DateTime.now(),
    fields: ((j['fields'] as List?) ?? const []).map((e) => '$e').toList(),
    size: (j['size'] as num?)?.toInt() ?? 0,
  );
}

class TemplateStore {
  static const _listKey = 'uploaded_templates_v1';
  static String _bytesKey(String id) => 'tpl_bytes_$id';

  /// Ҳаҷми ниҳоии файл барои нигоҳдорӣ дар барнома.
  static const maxBytes = 5 * 1024 * 1024;

  static Future<List<UploadedTemplate>> list() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final data = jsonDecode(prefs.getString(_listKey) ?? '[]') as List;
      final items = [
        for (final e in data)
          UploadedTemplate.fromJson((e as Map).cast<String, dynamic>()),
      ];
      items.sort((a, b) => b.created.compareTo(a.created));
      return items;
    } catch (_) {
      return [];
    }
  }

  static Future<Uint8List?> bytes(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = prefs.getString(_bytesKey(id));
    if (encoded == null) return null;
    try {
      return base64Decode(encoded);
    } catch (_) {
      return null;
    }
  }

  /// Файлро месанҷад (Word/Excel, ҷойҳои пуркунӣ) — бе нигоҳ доштан.
  /// Натиҷа: (навъ, майдонҳо). Хато — FormatException бо паёми тоҷикӣ.
  static (TplKind, List<String>) inspect(String fileName, Uint8List data) {
    final ext = fileName.split('.').last.toLowerCase();
    if (data.length > maxBytes) {
      throw const FormatException('Файл аз 5 МБ калон аст.');
    }
    return switch (ext) {
      'docx' => (TplKind.docx, DocxTemplate.parse(data).fields),
      'xlsx' => (TplKind.xlsx, XlsxTemplate.parse(data).fields),
      _ => throw const FormatException(
        'Танҳо файлҳои Word (.docx) ва Excel (.xlsx) қабул мешаванд.',
      ),
    };
  }

  static Future<UploadedTemplate> add({
    required String title,
    required int group,
    required String fileName,
    required Uint8List data,
  }) async {
    final (kind, fields) = inspect(fileName, data);
    final random = Random.secure();
    final id = List.generate(
      12,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    final item = UploadedTemplate(
      id: id,
      title: title.trim(),
      group: group,
      fileName: fileName,
      kind: kind,
      created: DateTime.now(),
      fields: fields,
      size: data.length,
    );
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_bytesKey(id), base64Encode(data))) {
      throw const FormatException(
        'Нигоҳ доштани файл имкон надошт (ҷой нест).',
      );
    }
    final items = await list();
    await prefs.setString(
      _listKey,
      jsonEncode([item, ...items].map((e) => e.toJson()).toList()),
    );
    return item;
  }

  static Future<void> remove(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final items = (await list()).where((e) => e.id != id).toList();
    await prefs.setString(
      _listKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
    await prefs.remove(_bytesKey(id));
  }
}
