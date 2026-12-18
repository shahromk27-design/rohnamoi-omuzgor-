// lib/namuna/admin/admin_repo.dart
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../cloud/auth_service.dart';
import '../../office.dart';
import '../namuna_models.dart';
import '../namuna_repo.dart';
import '../namuna_sync.dart';

/// Ёрдамчии админ (корбар бо нақши editor).
class Helper {
  const Helper(this.username, this.fullName, this.school);
  final String username, fullName, school;
}

/// Амалҳои танҳо барои админ ва ёрдамчӣ (RLS дар сервер месанҷад).
class AdminRepo {
  static Future<void> updateTemplate(
    DocTemplate t, {
    required String categoryId,
    required String title,
    required String description,
    required DateTime? dueDate,
    required bool published,
  }) => _guard(
    () => supabase
        .from('doc_templates')
        .update({
          'category_id': categoryId,
          'title': title.trim(),
          'description': description.trim(),
          'due_date': dueDate?.toIso8601String().substring(0, 10),
          'published': published,
        })
        .eq('id', t.id),
  );

  static Future<void> setPublished(DocTemplate t, bool value) => _guard(
    () => supabase
        .from('doc_templates')
        .update({'published': value})
        .eq('id', t.id),
  );

  /// Файли намунаро бо файли нав иваз мекунад (ном ва категория мемонанд).
  static Future<void> replaceFile(
    DocTemplate t,
    String fileName,
    Uint8List bytes,
  ) => _guard(() async {
    final kind = DocKind.fromFileName(fileName);
    if (kind == null) {
      throw const FormatException('Танҳо Word, Excel ё PDF қабул мешавад.');
    }
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final path = '${t.categoryId}/${t.id}_$stamp.${kind.extension}';
    await supabase.storage
        .from('templates')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: kind.mime),
        );
    await supabase
        .from('doc_templates')
        .update({
          'file_path': path,
          'file_name': fileName,
          'kind': kind.name,
          'size': bytes.length,
        })
        .eq('id', t.id);
    await supabase.storage.from('templates').remove([t.filePath]);
  });

  /// Тартиби категорияҳоро нигоҳ медорад (sort = 1, 2, 3…).
  static Future<void> saveOrder(List<DocCategory> ordered) => _guard(() async {
    for (final (i, c) in ordered.indexed) {
      if (c.sort != i + 1) {
        await supabase
            .from('doc_categories')
            .update({'sort': i + 1})
            .eq('id', c.id);
      }
    }
  });

  static Future<List<Helper>> helpers() => _guard(() async {
    final rows = await supabase
        .from('profiles')
        .select('username, full_name, school')
        .eq('role', 'editor')
        .order('username');
    return [
      for (final r in rows)
        Helper(
          r['username'] as String? ?? '',
          r['full_name'] as String? ?? '',
          r['school'] as String? ?? '',
        ),
    ];
  });

  /// teacher ↔ editor (танҳо admin).
  static Future<void> setRole(String username, String role) => _guard(
    () => supabase.rpc(
      'set_user_role',
      params: {'p_username': username.trim(), 'p_role': role},
    ),
  );

  /// Ҳуҷҷати омӯзгорро барои дидан мекушояд (нусхаи алоҳида, ба омӯзгор
  /// бар намегардад) ва ҳолатро «Дида шуд» мекунад.
  static Future<void> openForReview(UserDoc d) async {
    final bytes = await NamunaRepo.downloadUserDoc(d);
    final name =
        '${safeName(d.ownerName)} - ${safeName(d.title)} (в${d.version}).${d.kind.extension}';
    if (kIsWeb || !NamunaSync.isDesktop) {
      await saveBytes(name, bytes);
    } else {
      final sep = Platform.pathSeparator;
      final dir = Directory('${NamunaSync.folder.path}${sep}Маъмурият');
      await dir.create(recursive: true);
      final file = File('${dir.path}$sep$name');
      await file.writeAsBytes(bytes, flush: true);
      if (!await launchUrl(Uri.file(file.path))) {
        throw const FormatException('Word ё WPS Office ёфт нашуд.');
      }
    }
    if (d.status != DocStatus.seen) await NamunaRepo.markSeen(d);
  }

  static Future<void> download(UserDoc d) async {
    final bytes = await NamunaRepo.downloadUserDoc(d);
    await saveBytes(
      '${safeName(d.ownerName)} - ${safeName(d.title)}.${d.kind.extension}',
      bytes,
    );
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FormatException {
      rethrow;
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        throw const FormatException('Барои ин амал ҳуқуқ надоред.');
      }
      if (e.code == 'P0002') throw const FormatException('Корбар ёфт нашуд.');
      throw FormatException('Хатои база: ${e.message}');
    } on StorageException catch (e) {
      throw FormatException('Хатои файл: ${e.message}');
    } catch (_) {
      throw const FormatException('Пайваст нашуд. Интернетро санҷед.');
    }
  }
}
