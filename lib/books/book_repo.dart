// lib/books/book_repo.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../cloud/auth_service.dart';
import '../namuna/namuna_sync.dart';
import '../office.dart';
import '../open_in_office.dart';
import '../ui/common.dart' show openLink;
import 'book_models.dart';

/// Маълумоти китоб барои сохтан ё таҳрир.
typedef BookForm = ({
  String sectionId,
  String title,
  String authors,
  String year,
  String language,
  String description,
  String url,
  bool published,
  String? fileName,
  Uint8List? bytes,
});

/// Кор бо Supabase барои «Китобҳои дарсӣ».
class BookRepo {
  static const _bucket = 'books';

  static Stream<List<BookSection>> watchSections() => supabase
      .from('book_sections')
      .stream(primaryKey: ['id'])
      .order('sort', ascending: true)
      .map((rows) => rows.map(BookSection.fromJson).toList());

  static Stream<List<Book>> watchBooks() => supabase
      .from('books')
      .stream(primaryKey: ['id'])
      .order('title', ascending: true)
      .map((rows) => rows.map(Book.fromJson).toList());

  // ---------- Хондан ----------

  /// PDF-ро дар барномаи компютер мекушояд ё пайвандро дар браузер.
  /// Дар компютер китоб як бор боргирӣ мешавад ва дар
  /// Documents\\Роҳнамо\\Китобҳо мемонад — бори дуюм фавран кушода мешавад.
  static Future<void> open(Book b) => _guard(() async {
    if (!b.hasFile) {
      await openLink(Uri.parse(b.url));
      return;
    }
    if (!NamunaSync.isDesktop) {
      final bytes = await supabase.storage.from(_bucket).download(b.pdfPath);
      await openInOffice(_fileName(b), bytes);
      return;
    }
    final file = cachedFile(b);
    if (!await file.exists() || await file.length() != b.size) {
      final bytes = await supabase.storage.from(_bucket).download(b.pdfPath);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes, flush: true);
    }
    if (!await launchUrl(Uri.file(file.path))) {
      throw const FormatException(
        'Барномаи PDF ёфт нашуд. Adobe Reader ё браузерро насб кунед.',
      );
    }
  });

  /// Нусхаи китоб дар компютер (барои кушодани зуд).
  static File cachedFile(Book b) {
    final sep = Platform.pathSeparator;
    return File(
      '${NamunaSync.folder.path}${sep}Китобҳо$sep${safeName(b.title)}_${b.id.substring(0, 6)}.pdf',
    );
  }

  /// Оё китоб аллакай дар компютер ҳаст (бе интернет кушода мешавад).
  static bool isCached(Book b) {
    if (!NamunaSync.isDesktop || !b.hasFile) return false;
    final f = cachedFile(b);
    return f.existsSync() && f.lengthSync() == b.size;
  }

  static Future<void> download(Book b) => _guard(() async {
    if (!b.hasFile) {
      await openLink(Uri.parse(b.url));
      return;
    }
    final bytes = await supabase.storage.from(_bucket).download(b.pdfPath);
    await saveBytes(_fileName(b), bytes);
  });

  static String _fileName(Book b) {
    final ext = b.pdfName.contains('.') ? b.pdfName.split('.').last : 'pdf';
    return '${safeName(b.title)}.$ext';
  }

  // ---------- Идора (admin ва ёрдамчӣ) ----------

  static Future<void> saveSection({
    String? id,
    required int grade,
    required String title,
    required int sort,
  }) => _guard(() async {
    final data = {'grade': grade, 'title': title.trim(), 'sort': sort};
    if (id == null) {
      await supabase.from('book_sections').insert(data);
    } else {
      await supabase.from('book_sections').update(data).eq('id', id);
    }
  });

  /// Якчанд фанро якбора илова мекунад (масалан, рӯйхати стандартӣ).
  static Future<void> addSections(int grade, List<String> titles, int start) =>
      _guard(() async {
        if (titles.isEmpty) return;
        await supabase.from('book_sections').insert([
          for (final (i, t) in titles.indexed)
            {'grade': grade, 'title': t, 'sort': start + i},
        ]);
      });

  static Future<void> deleteSection(String id) =>
      _guard(() async => supabase.from('book_sections').delete().eq('id', id));

  /// Сохтан (book == null) ё таҳрири китоб. Файли нав ихтиёрӣ аст.
  static Future<void> saveBook(BookForm f, {Book? book}) => _guard(() async {
    var path = book?.pdfPath ?? '';
    var name = book?.pdfName ?? '';
    var size = book?.size ?? 0;
    final bytes = f.bytes;
    if (bytes != null && f.fileName != null) {
      final r = Random.secure();
      final id = List.generate(12, (_) => r.nextInt(36).toRadixString(36)).join();
      final ext = f.fileName!.split('.').last.toLowerCase();
      final newPath = '${f.sectionId}/$id.$ext';
      await supabase.storage
          .from(_bucket)
          .uploadBinary(
            newPath,
            bytes,
            fileOptions: const FileOptions(contentType: 'application/pdf'),
          );
      if (path.isNotEmpty) {
        await supabase.storage.from(_bucket).remove([path]);
      }
      path = newPath;
      name = f.fileName!;
      size = bytes.length;
    }
    final data = {
      'section_id': f.sectionId,
      'title': f.title.trim(),
      'authors': f.authors.trim(),
      'year': f.year.trim(),
      'language': f.language.trim(),
      'description': f.description.trim(),
      'url': f.url.trim(),
      'published': f.published,
      'pdf_path': path,
      'pdf_name': name,
      'size': size,
    };
    if (book == null) {
      await supabase.from('books').insert(data);
    } else {
      await supabase.from('books').update(data).eq('id', book.id);
    }
  });

  static Future<void> deleteBook(Book b) => _guard(() async {
    if (b.hasFile) await supabase.storage.from(_bucket).remove([b.pdfPath]);
    await supabase.from('books').delete().eq('id', b.id);
  });

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FormatException {
      rethrow;
    } on StorageException catch (e) {
      throw FormatException(
        e.statusCode == '413'
            ? 'Файл аз 50 МБ калон аст. PDF-ро хурдтар кунед ё пайванд гузоред.'
            : 'Хатои файл: ${e.message}',
      );
    } on PostgrestException catch (e) {
      if (e.code == '42501') {
        throw const FormatException('Барои ин амал ҳуқуқ надоред.');
      }
      throw FormatException('Хатои база: ${e.message}');
    } catch (_) {
      throw const FormatException('Пайваст нашуд. Интернетро санҷед.');
    }
  }
}
