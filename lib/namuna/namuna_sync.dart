// lib/namuna/namuna_sync.dart
import 'dart:async';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import '../office.dart';
import 'namuna_models.dart';
import 'namuna_repo.dart';

/// Хабар дар бораи нигоҳдорӣ (барои SnackBar дар саҳифа).
class NamunaEvent {
  const NamunaEvent(this.text, {this.ok = true});
  final String text;
  final bool ok;
}

/// Кушодани ҳуҷҷат дар Word/WPS ва пайгирии Ctrl+S.
/// Ҳар нигоҳдорӣ дар Word худкор ба база ва ба маъмурият меравад.
class NamunaSync {
  static final _events = StreamController<NamunaEvent>.broadcast();
  static Stream<NamunaEvent> get events => _events.stream;
  static void emit(NamunaEvent e) => _events.add(e);

  /// Ҳуҷҷатҳое, ки ҳозир дар Word кушодаанд (роҳи файл → сессия).
  static final _sessions = <String, DocSession>{};

  static bool get isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  /// Ҷузвдони корӣ: Documents\Роҳнамо
  static Directory get folder {
    final sep = Platform.pathSeparator;
    final home =
        Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
    final base = home == null
        ? Directory.systemTemp.path
        : '$home${sep}Documents';
    return Directory('$base${sep}Роҳнамо');
  }

  /// Намунаи админро ҳамчун ҳуҷҷати нави омӯзгор мекушояд.
  /// Натиҷа: true — дар Word кушода шуд; false — танҳо боргирӣ шуд (телефон).
  static Future<bool> openTemplate(
    DocTemplate t,
    String categoryTitle,
    Uint8List bytes,
  ) async {
    final name = '${safeName(t.title)}.${t.kind.extension}';
    if (!isDesktop) {
      await saveBytes(name, bytes);
      return false;
    }
    final file = await _uniqueFile(safeName(t.title), t.kind.extension);
    await file.writeAsBytes(bytes, flush: true);
    final session = DocSession(
      file: file,
      title: t.title,
      categoryTitle: categoryTitle,
      template: t,
    );
    await _startAndLaunch(session);
    return true;
  }

  /// Ҳуҷҷати пештар фиристодаи омӯзгорро барои ислоҳ мекушояд.
  static Future<bool> openMyDoc(UserDoc d) async {
    final existing = _sessions.values.where((s) => s.docId == d.id).firstOrNull;
    if (existing != null && await existing.file.exists()) {
      await _launch(existing.file);
      return true;
    }
    final bytes = await NamunaRepo.downloadUserDoc(d);
    if (!isDesktop) {
      await saveBytes(d.fileName, bytes);
      return false;
    }
    final file = await _uniqueFile(
      '${safeName(d.title)}_${d.id.substring(0, 4)}',
      d.kind.extension,
    );
    await file.writeAsBytes(bytes, flush: true);
    final session = DocSession(
      file: file,
      title: d.title,
      categoryTitle: d.categoryTitle,
      docId: d.id,
    );
    await _startAndLaunch(session);
    return true;
  }

  /// Файли тайёрро аз компютер/телефон интихоб карда мефиристад.
  /// replace — ҳуҷҷати мавҷуда (версияи нав); вагарна ҳуҷҷати нав аз намуна.
  static Future<UserDoc?> pickAndSubmit({
    DocTemplate? template,
    String categoryTitle = '',
    UserDoc? replace,
  }) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['docx', 'doc', 'xlsx', 'xls'],
      withData: true,
    );
    final picked = result?.files.firstOrNull;
    final bytes = picked?.bytes;
    if (picked == null || bytes == null) return null;
    return NamunaRepo.submit(
      title: replace?.title ?? template?.title ?? picked.name,
      fileName: picked.name,
      bytes: bytes,
      template: template,
      categoryTitle: replace?.categoryTitle ?? categoryTitle,
      docId: replace?.id,
    );
  }

  static Future<void> _startAndLaunch(DocSession session) async {
    _sessions[session.file.path] = session;
    await session.start();
    await _launch(session.file);
  }

  static Future<void> _launch(File file) async {
    if (!await launchUrl(Uri.file(file.path))) {
      throw const FormatException(
        'Word ё WPS Office ёфт нашуд. Яке аз онҳоро насб кунед.',
      );
    }
  }

  static Future<File> _uniqueFile(String base, String ext) async {
    final dir = folder;
    await dir.create(recursive: true);
    final sep = Platform.pathSeparator;
    var file = File('${dir.path}$sep$base.$ext');
    var n = 2;
    while (await file.exists()) {
      file = File('${dir.path}$sep$base ($n).$ext');
      n++;
    }
    return file;
  }
}

/// Як ҳуҷҷати кушода дар Word: ҳар 2 сония тағйири файлро месанҷад.
class DocSession {
  DocSession({
    required this.file,
    required this.title,
    required this.categoryTitle,
    this.template,
    this.docId,
  });
  final File file;
  final String title, categoryTitle;
  final DocTemplate? template;

  /// id дар база — пас аз нигоҳдории аввал пайдо мешавад.
  String? docId;

  Timer? _timer;
  DateTime? _modified;
  int? _size;
  DateTime? _candidate;
  bool _busy = false;

  Future<void> start() async {
    final st = await file.stat();
    _modified = st.modified;
    _size = st.size;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _tick());
  }

  void stop() => _timer?.cancel();

  Future<void> _tick() async {
    if (_busy) return;
    _busy = true;
    try {
      if (!await file.exists()) return;
      final st = await file.stat();
      if (st.modified == _modified && st.size == _size) {
        _candidate = null;
        return;
      }
      // Интизор мешавем, то Word навиштанро тамом кунад (2 санҷиши якхела).
      if (_candidate != st.modified) {
        _candidate = st.modified;
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length < 100) return;
      _modified = st.modified;
      _size = st.size;
      _candidate = null;
      final ext = file.path.split('.').last;
      final doc = await NamunaRepo.submit(
        title: title,
        fileName: '${safeName(title)}.$ext',
        bytes: bytes,
        template: template,
        categoryTitle: categoryTitle,
        docId: docId,
      );
      docId = doc.id;
      NamunaSync.emit(
        NamunaEvent('«$title» нигоҳ дошта шуд ва ба маъмурият рафт (в${doc.version})'),
      );
    } on FileSystemException {
      // Word файлро ҳоло банд кардааст — дафъаи дигар боз месанҷем.
    } on FormatException catch (e) {
      NamunaSync.emit(
        NamunaEvent('«$title» фиристода нашуд: ${e.message}', ok: false),
      );
    } catch (_) {
      NamunaSync.emit(
        NamunaEvent('«$title» фиристода нашуд. Интернетро санҷед.', ok: false),
      );
    } finally {
      _busy = false;
    }
  }
}
