// lib/office_tpl/filled_store.dart
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

/// Ҳуҷҷати пуркардаи омӯзгор (аз намунаи боршуда).
/// Ҳар нигоҳдорӣ ҳамчун «нав» ё «таҳрир» ба НАВБАТИ ФИРИСТОДАН ба admin меравад.
/// Вақте ки Supabase ва admin тайёр шаванд, навбат худкор фиристода мешавад.
class FilledDoc {
  FilledDoc({
    required this.id,
    required this.templateId,
    required this.title,
    required this.values,
    required this.updated,
    this.edits = 0,
  });
  final String id, templateId;
  String title;
  Map<String, String> values;
  DateTime updated;

  /// Чанд маротиба таҳрир шудааст (0 — нав).
  int edits;

  Map<String, dynamic> toJson() => {
    'id': id,
    'templateId': templateId,
    'title': title,
    'values': values,
    'updated': updated.toIso8601String(),
    'edits': edits,
  };

  factory FilledDoc.fromJson(Map<String, dynamic> j) => FilledDoc(
    id: j['id'] as String,
    templateId: j['templateId'] as String,
    title: j['title'] as String? ?? 'Ҳуҷҷат',
    values: ((j['values'] as Map?) ?? const {}).map(
      (k, v) => MapEntry('$k', '$v'),
    ),
    updated: DateTime.tryParse(j['updated'] as String? ?? '') ?? DateTime.now(),
    edits: (j['edits'] as num?)?.toInt() ?? 0,
  );
}

/// Як сабт дар навбати фиристодан ба admin.
class AdminReport {
  const AdminReport({
    required this.docId,
    required this.templateId,
    required this.title,
    required this.action,
    required this.values,
    required this.time,
  });
  final String docId, templateId, title;

  /// «нав» ё «таҳрир».
  final String action;
  final Map<String, String> values;
  final DateTime time;

  Map<String, dynamic> toJson() => {
    'docId': docId,
    'templateId': templateId,
    'title': title,
    'action': action,
    'values': values,
    'time': time.toIso8601String(),
  };
}

class FilledStore {
  static const _docsKey = 'filled_docs_v1';
  static const _queueKey = 'admin_queue_v1';

  static Future<List<FilledDoc>> list() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final data = jsonDecode(prefs.getString(_docsKey) ?? '[]') as List;
      final items = [
        for (final e in data)
          FilledDoc.fromJson((e as Map).cast<String, dynamic>()),
      ];
      items.sort((a, b) => b.updated.compareTo(a.updated));
      return items;
    } catch (_) {
      return [];
    }
  }

  static String newId() {
    final random = Random.secure();
    return List.generate(
      12,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  /// Нигоҳ медорад ва нусхаро ба навбати admin мегузорад.
  static Future<FilledDoc> save(FilledDoc doc, {required bool isNew}) async {
    final prefs = await SharedPreferences.getInstance();
    if (!isNew) doc.edits++;
    doc.updated = DateTime.now();
    final items = (await list()).where((e) => e.id != doc.id).toList();
    if (!await prefs.setString(
      _docsKey,
      jsonEncode([doc, ...items].map((e) => e.toJson()).toList()),
    )) {
      throw const FormatException('Нигоҳ доштан имкон надошт.');
    }
    final queue = _queue(prefs)
      ..add(
        AdminReport(
          docId: doc.id,
          templateId: doc.templateId,
          title: doc.title,
          action: isNew ? 'нав' : 'таҳрир',
          values: Map.of(doc.values),
          time: doc.updated,
        ).toJson(),
      );
    await prefs.setString(_queueKey, jsonEncode(queue));
    return doc;
  }

  static Future<void> remove(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final items = (await list()).where((e) => e.id != id).toList();
    await prefs.setString(
      _docsKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  /// Чанд ҳисобот дар навбати фиристодан ба admin аст.
  static Future<int> pendingCount() async =>
      _queue(await SharedPreferences.getInstance()).length;

  static List<Map<String, dynamic>> _queue(SharedPreferences prefs) {
    try {
      return [
        for (final e in jsonDecode(prefs.getString(_queueKey) ?? '[]') as List)
          (e as Map).cast<String, dynamic>(),
      ];
    } catch (_) {
      return [];
    }
  }
}
