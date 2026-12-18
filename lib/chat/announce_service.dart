// lib/chat/announce_service.dart
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../cloud/auth_service.dart';
import 'chat_files.dart';
import 'chat_models.dart';

/// Як эълони маъмурият.
class Announcement {
  const Announcement({
    required this.id,
    required this.body,
    required this.authorId,
    required this.authorName,
    required this.time,
    this.file,
  });
  final int id;
  final String body, authorId, authorName;
  final DateTime time;
  final ChatAttachment? file;

  factory Announcement.fromJson(Map<String, dynamic> j) => Announcement(
    id: (j['id'] as num).toInt(),
    body: j['body'] as String? ?? '',
    authorId: j['author'] as String? ?? '',
    authorName: j['author_name'] as String? ?? 'Маъмурият',
    time:
        DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal() ??
        DateTime.now(),
    file: ChatFiles.fromRow(j),
  );
}

/// Канали «Эълонҳои мактаб»: admin ва ёрдамчиён менависанд, ҳама мехонанд.
class AnnounceService {
  static const _table = 'announcements';
  static const _seenKey = 'announce_seen_v1';

  static Stream<List<Announcement>> watch() => supabase
      .from(_table)
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: true)
      .map((rows) => rows.map(Announcement.fromJson).toList());

  static Future<void> post(String text, {ChatAttachment? file}) async {
    try {
      final fields = <String, Object>{'body': text.trim()};
      if (file != null) {
        fields['file_path'] = await ChatFiles.upload('announce', file);
        fields['file_name'] = file.name;
        fields['file_size'] = file.bytes.length;
      }
      await supabase.from(_table).insert(fields);
    } on FormatException {
      rethrow;
    } on PostgrestException catch (e) {
      throw FormatException(
        e.code == '42501'
            ? 'Эълонро танҳо маъмурият менависад.'
            : 'Хатои база: ${e.message}',
      );
    } catch (_) {
      throw const FormatException('Эълон фиристода нашуд. Интернетро санҷед.');
    }
  }

  static Future<void> delete(int id) async {
    try {
      await supabase.from(_table).delete().eq('id', id);
    } catch (_) {
      throw const FormatException('Эълон нест карда нашуд.');
    }
  }

  static bool isMine(Announcement a) => a.authorId == AuthService.user?.id;

  /// Вақти охирин хондани эълонҳо (дар ҳамин дастгоҳ).
  static Future<DateTime> lastSeen() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_seenKey);
    return ms == null
        ? DateTime.fromMillisecondsSinceEpoch(0)
        : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_seenKey, DateTime.now().millisecondsSinceEpoch);
  }
}
