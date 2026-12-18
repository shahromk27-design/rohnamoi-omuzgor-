// lib/namuna/namuna_repo.dart
import 'dart:math';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../cloud/auth_service.dart';
import 'namuna_models.dart';

/// Кор бо Supabase барои «Намунаҳо»: категорияҳо, намунаҳои админ,
/// ҳуҷҷатҳои омӯзгорон ва файлҳо дар Storage.
class NamunaRepo {
  static const _tplBucket = 'templates';
  static const _userBucket = 'user-docs';

  // ---------- Хондан (Realtime) ----------

  static Stream<List<DocCategory>> watchCategories() => supabase
      .from('doc_categories')
      .stream(primaryKey: ['id'])
      .order('sort', ascending: true)
      .map((rows) => rows.map(DocCategory.fromJson).toList());

  static Stream<List<DocTemplate>> watchTemplates() => supabase
      .from('doc_templates')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map(DocTemplate.fromJson).toList());

  /// Ҳуҷҷатҳои худи омӯзгор.
  static Stream<List<UserDoc>> watchMyDocs() {
    final id = AuthService.user?.id ?? '';
    return supabase
        .from('user_docs')
        .stream(primaryKey: ['id'])
        .eq('owner', id)
        .order('updated_at', ascending: false)
        .map((rows) => rows.map(UserDoc.fromJson).toList());
  }

  /// Ҳамаи ҳуҷҷатҳо (танҳо барои админ ва ёрдамчӣ — RLS месанҷад).
  static Stream<List<UserDoc>> watchAllDocs() => supabase
      .from('user_docs')
      .stream(primaryKey: ['id'])
      .order('updated_at', ascending: false)
      .map((rows) => rows.map(UserDoc.fromJson).toList());

  // ---------- Файлҳо ----------

  static Future<Uint8List> downloadTemplate(DocTemplate t) =>
      _guard(() => supabase.storage.from(_tplBucket).download(t.filePath));

  static Future<Uint8List> downloadUserDoc(UserDoc d) =>
      _guard(() => supabase.storage.from(_userBucket).download(d.filePath));

  // ---------- Омӯзгор: фиристодани ҳуҷҷат ----------

  /// Ҳуҷҷати навро месозад ё мавҷударо (docId) иваз мекунад.
  /// Нусха худкор ба админ меравад (ҷадвали user_docs + Realtime).
  static Future<UserDoc> submit({
    required String title,
    required String fileName,
    required Uint8List bytes,
    DocTemplate? template,
    String categoryTitle = '',
    String? docId,
  }) => _guard(() async {
    final uid = AuthService.user?.id;
    if (uid == null) throw const FormatException('Аввал ворид шавед.');
    final kind = DocKind.fromFileName(fileName) ?? DocKind.docx;
    final id = docId ?? _uuid();
    final path = '$uid/$id.${kind.extension}';
    await supabase.storage
        .from(_userBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(upsert: true, contentType: kind.mime),
        );
    final data = {
      'title': title.trim().isEmpty ? 'Ҳуҷҷат' : title.trim(),
      'file_path': path,
      'file_name': fileName,
      'kind': kind.name,
      'size': bytes.length,
    };
    final row = docId == null
        ? await supabase
              .from('user_docs')
              .insert({
                ...data,
                'id': id,
                'template_id': template?.id,
                'category_title': categoryTitle,
              })
              .select()
              .single()
        : await supabase
              .from('user_docs')
              .update(data)
              .eq('id', id)
              .select()
              .single();
    return UserDoc.fromJson(row);
  });

  static Future<void> deleteMyDoc(UserDoc d) => _guard(() async {
    await supabase.storage.from(_userBucket).remove([d.filePath]);
    await supabase.from('user_docs').delete().eq('id', d.id);
  });

  // ---------- Админ ва ёрдамчӣ ----------

  static Future<void> markSeen(UserDoc d) => _guard(
    () => supabase.from('user_docs').update({'status': 'seen'}).eq('id', d.id),
  );

  static Future<void> saveCategory({
    String? id,
    required String title,
    String icon = 'folder',
    int color = 0,
    int sort = 0,
  }) => _guard(() async {
    final data = {'title': title.trim(), 'icon': icon, 'color': color, 'sort': sort};
    if (id == null) {
      await supabase.from('doc_categories').insert(data);
    } else {
      await supabase.from('doc_categories').update(data).eq('id', id);
    }
  });

  static Future<void> deleteCategory(String id) =>
      _guard(() => supabase.from('doc_categories').delete().eq('id', id));

  /// Намунаи навро бор мекунад (файл + сатр).
  static Future<void> uploadTemplate({
    required String categoryId,
    required String title,
    required String fileName,
    required Uint8List bytes,
    String description = '',
    DateTime? dueDate,
  }) => _guard(() async {
    final kind = DocKind.fromFileName(fileName);
    if (kind == null) {
      throw const FormatException(
        'Танҳо файлҳои Word, Excel ва PDF қабул мешаванд.',
      );
    }
    final path = '$categoryId/${_uuid()}.${kind.extension}';
    await supabase.storage
        .from(_tplBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: kind.mime),
        );
    await supabase.from('doc_templates').insert({
      'category_id': categoryId,
      'title': title.trim(),
      'description': description.trim(),
      'file_path': path,
      'file_name': fileName,
      'kind': kind.name,
      'size': bytes.length,
      'due_date': dueDate?.toIso8601String().substring(0, 10),
    });
  });

  /// Нашр ё пинҳон кардани намуна (омӯзгорон пинҳонро намебинанд).
  static Future<void> setPublished(DocTemplate t, bool value) => _guard(
    () => supabase
        .from('doc_templates')
        .update({'published': value})
        .eq('id', t.id),
  );

  static Future<void> deleteTemplate(DocTemplate t) => _guard(() async {
    await supabase.storage.from(_tplBucket).remove([t.filePath]);
    await supabase.from('doc_templates').delete().eq('id', t.id);
  });

  // ---------- Ёрирасон ----------

  /// UUID v4 барои id ва номи файл.
  static String _uuid() {
    final r = Random.secure();
    final b = List<int>.generate(16, (_) => r.nextInt(256));
    b[6] = (b[6] & 0x0f) | 0x40;
    b[8] = (b[8] & 0x3f) | 0x80;
    final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-'
        '${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  /// Хатоҳои Supabase-ро ба паёми фаҳмои тоҷикӣ табдил медиҳад.
  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FormatException {
      rethrow;
    } on StorageException catch (e) {
      throw FormatException(_storageMessage(e));
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        throw const FormatException('Барои ин амал ҳуқуқ надоред.');
      }
      throw FormatException('Хатои база: ${e.message}');
    } catch (_) {
      throw const FormatException('Пайваст нашуд. Интернетро санҷед.');
    }
  }

  static String _storageMessage(StorageException e) {
    final s = '${e.statusCode}';
    if (s == '403' || e.message.toLowerCase().contains('policy')) {
      return 'Барои ин файл ҳуқуқ надоред.';
    }
    if (s == '413') return 'Файл аз 50 МБ калон аст.';
    if (s == '404') return 'Файл ёфт нашуд.';
    return 'Хатои файл: ${e.message}';
  }
}
