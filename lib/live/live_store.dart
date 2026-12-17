// lib/live/live_store.dart
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../cloud/supabase_config.dart';
import 'live_lesson.dart';

/// Нигоҳдории дарсҳои зинда.
/// Агар Supabase пайваст ва корбар ворид шуда бошад — дар сервер (ҳама мебинанд),
/// вагарна — дар ҳамин дастгоҳ (барои санҷиш).
abstract class LiveStore {
  Stream<List<LiveLesson>> watch();
  Future<void> save(LiveLesson lesson);
  Future<void> remove(String id, {bool auto = false});
  Future<bool> canCreate();

  /// Сохтани худкори вохӯрӣ дар Zoom (танҳо бо Supabase).
  bool get canAuto => isCloud;
  Future<LiveLesson> createAuto(LiveLesson draft);
  Future<void> updateAuto(LiveLesson lesson);

  /// Пайванди оғози вохӯрӣ барои баранда (start_url аз Zoom).
  Future<String> startUrl(String id);
  Future<String> currentName();
  bool get isCloud;

  static LiveStore create() {
    if (supabaseConfigured) {
      try {
        final client = Supabase.instance.client;
        if (client.auth.currentUser != null) return CloudLiveStore(client);
      } catch (_) {
        // Supabase ҳанӯз оғоз нашудааст — ба нигоҳдории маҳаллӣ мегузарем.
      }
    }
    return LocalLiveStore();
  }

  static String newId() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  }
}

class LocalLiveStore implements LiveStore {
  static const _key = 'live_lessons_v1';
  final _controller = StreamController<List<LiveLesson>>.broadcast();
  List<LiveLesson> _items = [];

  @override
  bool get isCloud => false;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      _items = [];
    } else {
      try {
        _items = (jsonDecode(raw) as List)
            .whereType<Map<String, dynamic>>()
            .map(LiveLesson.fromJson)
            .toList();
      } catch (_) {
        _items = [];
      }
    }
    _items.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    _controller.add(List.unmodifiable(_items));
  }

  Future<void> _write() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_items.map((e) => e.toJson()).toList()));
    _items.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    _controller.add(List.unmodifiable(_items));
  }

  @override
  Stream<List<LiveLesson>> watch() {
    _load();
    return _controller.stream;
  }

  @override
  Future<void> save(LiveLesson lesson) async {
    _items = [..._items.where((e) => e.id != lesson.id), lesson];
    await _write();
  }

  @override
  Future<void> remove(String id, {bool auto = false}) async {
    _items = _items.where((e) => e.id != id).toList();
    await _write();
  }

  static const _needCloud = FormatException(
    'Барои сохтани худкор дар Zoom ба Supabase ворид шавед.',
  );

  @override
  bool get canAuto => false;

  @override
  Future<LiveLesson> createAuto(LiveLesson draft) => throw _needCloud;

  @override
  Future<void> updateAuto(LiveLesson lesson) => throw _needCloud;

  @override
  Future<String> startUrl(String id) => throw _needCloud;

  @override
  Future<bool> canCreate() async => true;

  @override
  Future<String> currentName() async => '';
}

class CloudLiveStore implements LiveStore {
  CloudLiveStore(this.client);
  final SupabaseClient client;

  @override
  bool get isCloud => true;

  @override
  Stream<List<LiveLesson>> watch() => client
      .from('live_lessons')
      .stream(primaryKey: ['id'])
      .order('starts_at', ascending: true)
      .map((rows) => rows.map(LiveLesson.fromJson).toList());

  @override
  Future<void> save(LiveLesson lesson) async {
    final data = lesson.toJson()..remove('id');
    final isNew = lesson.id.isEmpty || lesson.id.length == 16;
    if (isNew) {
      await client.from('live_lessons').insert(data);
    } else {
      await client.from('live_lessons').update(data).eq('id', lesson.id);
    }
  }

  @override
  Future<void> remove(String id, {bool auto = false}) async {
    if (auto) {
      await _call({'action': 'delete', 'id': id});
    } else {
      await client.from('live_lessons').delete().eq('id', id);
    }
  }

  @override
  bool get canAuto => true;

  Map<String, dynamic> _payload(LiveLesson l) => {
    'title': l.title,
    'description': l.description,
    'starts_at': l.startsAt.toUtc().toIso8601String(),
    'minutes': l.minutes,
    'audience': l.audience,
    'host': l.host,
    'settings': l.settings,
  };

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    try {
      final res = await client.functions.invoke('zoom', body: body);
      final data = res.data;
      if (data is Map && data['error'] != null) {
        throw FormatException('${data['error']}');
      }
      return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
    } on FunctionException catch (e) {
      final details = e.details;
      final text = details is Map && details['error'] != null
          ? '${details['error']}'
          : 'Функсияи Zoom дар Supabase ҷавоб надод (${e.status}).';
      throw FormatException(text);
    }
  }

  @override
  Future<LiveLesson> createAuto(LiveLesson draft) async {
    final data = await _call({'action': 'create', ..._payload(draft)});
    final row = data['lesson'];
    if (row is! Map) throw const FormatException('Zoom вохӯриро насохт.');
    return LiveLesson.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> updateAuto(LiveLesson lesson) async {
    await _call({'action': 'update', 'id': lesson.id, ..._payload(lesson)});
  }

  @override
  Future<String> startUrl(String id) async {
    final data = await _call({'action': 'start', 'id': id});
    final url = data['start_url'];
    if (url is! String || url.isEmpty) {
      throw const FormatException('Zoom пайванди оғозро надод.');
    }
    return url;
  }

  Future<Map<String, dynamic>?> _profile() async {
    final id = client.auth.currentUser?.id;
    if (id == null) return null;
    return client.from('profiles').select().eq('id', id).maybeSingle();
  }

  @override
  Future<bool> canCreate() async {
    final p = await _profile();
    final role = p?['role'] as String? ?? 'teacher';
    return role == 'admin' || role == 'director';
  }

  @override
  Future<String> currentName() async {
    final p = await _profile();
    final full = (p?['full_name'] as String? ?? '').trim();
    return full.isNotEmpty ? full : (p?['username'] as String? ?? '');
  }
}
