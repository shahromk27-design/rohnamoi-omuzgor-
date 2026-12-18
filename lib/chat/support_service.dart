// lib/chat/support_service.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../cloud/auth_service.dart';
import '../cloud/supabase_config.dart';
import 'chat_files.dart';
import 'chat_models.dart';

/// Як паём дар гуфтугӯи «Мушовир» (омӯзгор ↔ маъмурият).
class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.teacher,
    required this.teacherName,
    required this.teacherSchool,
    required this.senderName,
    required this.fromAdmin,
    required this.body,
    required this.readByTeacher,
    required this.readByAdmin,
    required this.time,
    this.file,
  });
  final int id;
  final String teacher, teacherName, teacherSchool, senderName, body;
  final bool fromAdmin, readByTeacher, readByAdmin;
  final DateTime time;

  /// Файли замима (Word, Excel, PDF, расм) ё null.
  final ChatAttachment? file;

  /// Матн барои рӯйхат (агар танҳо файл бошад — номи файл).
  String get preview => body.isNotEmpty ? body : '📎 ${file?.name ?? 'файл'}';

  factory SupportMessage.fromJson(Map<String, dynamic> j) => SupportMessage(
    id: (j['id'] as num).toInt(),
    teacher: j['teacher'] as String? ?? '',
    teacherName: j['teacher_name'] as String? ?? '',
    teacherSchool: j['teacher_school'] as String? ?? '',
    senderName: j['sender_name'] as String? ?? '',
    fromAdmin: j['from_admin'] as bool? ?? false,
    body: j['body'] as String? ?? '',
    readByTeacher: j['read_by_teacher'] as bool? ?? false,
    readByAdmin: j['read_by_admin'] as bool? ?? false,
    time:
        DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal() ??
        DateTime.now(),
    file: ChatFiles.fromRow(j),
  );
}

/// Гуфтугӯи як омӯзгор (барои рӯйхати маъмурият).
class SupportThread {
  const SupportThread(this.teacher, this.messages);
  final String teacher;
  final List<SupportMessage> messages;

  SupportMessage get last => messages.last;
  String get name =>
      messages.map((m) => m.teacherName).firstWhere(
        (n) => n.isNotEmpty,
        orElse: () => 'Бе ном',
      );
  String get school => messages.last.teacherSchool;
  int get unread => messages.where((m) => !m.fromAdmin && !m.readByAdmin).length;
}

/// Кор бо ҷадвали support_messages.
class SupportService {
  static const _table = 'support_messages';

  /// Оё «Мушовир» ба маъмурият пайваст аст (Supabase + ворид шудан).
  static bool get available {
    if (!supabaseConfigured) return false;
    try {
      return AuthService.signedIn;
    } catch (_) {
      return false;
    }
  }

  /// Омӯзгор: паёмҳои гуфтугӯи худ.
  static Stream<List<SupportMessage>> watchMine() {
    final id = AuthService.user?.id ?? '';
    return supabase
        .from(_table)
        .stream(primaryKey: ['id'])
        .eq('teacher', id)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(SupportMessage.fromJson).toList());
  }

  /// Маъмурият: ҳамаи гуфтугӯҳо, навтарин дар боло.
  static Stream<List<SupportThread>> watchThreads() => supabase
      .from(_table)
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: true)
      .map((rows) {
        final byTeacher = <String, List<SupportMessage>>{};
        for (final r in rows) {
          final m = SupportMessage.fromJson(r);
          byTeacher.putIfAbsent(m.teacher, () => []).add(m);
        }
        final threads = [
          for (final e in byTeacher.entries) SupportThread(e.key, e.value),
        ];
        threads.sort((a, b) => b.last.time.compareTo(a.last.time));
        return threads;
      });

  /// Омӯзгор менависад (ба маъмурият). Файл ихтиёрӣ аст.
  static Future<void> send(String text, {ChatAttachment? file}) => _guard(
    () async => supabase.from(_table).insert({
      'body': text.trim(),
      ...await _fileFields(ChatFiles.supportFolder(), file),
    }),
  );

  /// Маъмурият ба омӯзгор ҷавоб медиҳад. Файл ихтиёрӣ аст.
  static Future<void> reply(
    String teacher,
    String text, {
    ChatAttachment? file,
  }) => _guard(
    () async => supabase.from(_table).insert({
      'teacher': teacher,
      'body': text.trim(),
      ...await _fileFields(ChatFiles.supportFolder(teacher), file),
    }),
  );

  static Future<Map<String, Object>> _fileFields(
    String folder,
    ChatAttachment? file,
  ) async {
    if (file == null) return const {};
    final path = await ChatFiles.upload(folder, file);
    return {
      'file_path': path,
      'file_name': file.name,
      'file_size': file.bytes.length,
    };
  }

  /// Омӯзгор ҷавобҳои маъмуриятро хонд.
  static Future<void> markReadByTeacher() async {
    final id = AuthService.user?.id;
    if (id == null) return;
    await _guard(
      () => supabase
          .from(_table)
          .update({'read_by_teacher': true})
          .eq('teacher', id)
          .eq('from_admin', true)
          .eq('read_by_teacher', false),
    );
  }

  /// Маъмурият паёмҳои омӯзгорро хонд.
  static Future<void> markReadByAdmin(String teacher) => _guard(
    () => supabase
        .from(_table)
        .update({'read_by_admin': true})
        .eq('teacher', teacher)
        .eq('from_admin', false)
        .eq('read_by_admin', false),
  );

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        throw const FormatException('Барои ин амал ҳуқуқ надоред.');
      }
      throw FormatException('Хатои база: ${e.message}');
    } catch (e) {
      if (e is FormatException) rethrow;
      throw const FormatException('Паём фиристода нашуд. Интернетро санҷед.');
    }
  }
}
