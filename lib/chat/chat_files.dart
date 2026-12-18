// lib/chat/chat_files.dart
import 'dart:math';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../cloud/auth_service.dart';
import 'chat_models.dart';

/// Файлҳои чат дар Supabase Storage (ҷузвдони chat-files).
class ChatFiles {
  static const _bucket = 'chat-files';

  /// Файлро бор мекунад ва роҳи онро бармегардонад.
  /// folder: «support/<id-и омӯзгор>» ё «announce».
  static Future<String> upload(String folder, ChatAttachment file) async {
    final ext = file.name.contains('.')
        ? file.name.split('.').last.toLowerCase()
        : 'bin';
    final r = Random.secure();
    final id = List.generate(10, (_) => r.nextInt(36).toRadixString(36)).join();
    final path = '$folder/${DateTime.now().millisecondsSinceEpoch}_$id.$ext';
    try {
      await supabase.storage
          .from(_bucket)
          .uploadBinary(path, file.bytes, fileOptions: const FileOptions());
    } on StorageException catch (e) {
      throw FormatException(
        e.statusCode == '413'
            ? 'Файл аз 20 МБ калон аст.'
            : 'Файл бор нашуд: ${e.message}',
      );
    }
    return path;
  }

  static Future<Uint8List> download(String path) async {
    try {
      return await supabase.storage.from(_bucket).download(path);
    } on StorageException {
      throw const FormatException('Файл боргирӣ нашуд.');
    }
  }

  /// Файли сервер ё файли дар хотира — ҳамеша bytes бармегардонад.
  static Future<Uint8List> bytesOf(ChatAttachment file) async {
    final path = file.remotePath;
    if (!file.isRemote || path == null) return file.bytes;
    return download(path);
  }

  /// Замима аз сатри база (file_path, file_name, file_size) ё null.
  static ChatAttachment? fromRow(Map<String, dynamic> j) {
    final path = j['file_path'] as String? ?? '';
    if (path.isEmpty) return null;
    return ChatAttachment(
      j['file_name'] as String? ?? 'файл',
      Uint8List(0),
      remotePath: path,
      remoteSize: (j['file_size'] as num?)?.toInt() ?? 0,
    );
  }

  /// Ҷузвдони «Мушовир»-и омӯзгор.
  static String supportFolder([String? teacher]) =>
      'support/${teacher ?? AuthService.user?.id ?? 'unknown'}';
}
