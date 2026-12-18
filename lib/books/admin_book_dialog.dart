// lib/books/admin_book_dialog.dart
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'book_models.dart';
import 'book_repo.dart';

/// Равзанаи илова (ё иваз) кардани китоб: танҳо фан ва файли PDF.
/// Номи китоб аз номи файл гирифта мешавад. Якчанд PDF-ро якбора интихоб кардан мумкин аст.
/// Натиҷа: true — нигоҳ дошта шуд.
Future<bool> showBookDialog(
  BuildContext context, {
  required List<BookSection> sections,
  required String sectionId,
  Book? book,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BookDialog(sections, sectionId, book),
    ) ??
    false;

class _BookDialog extends StatefulWidget {
  const _BookDialog(this.sections, this.sectionId, this.book);
  final List<BookSection> sections;
  final String sectionId;
  final Book? book;
  @override
  State<_BookDialog> createState() => _BookDialogState();
}

class _BookDialogState extends State<_BookDialog> {
  late String sectionId = widget.sectionId;
  List<PlatformFile> files = const [];
  String? error;
  String? progress;
  bool busy = false;

  bool get editing => widget.book != null;

  static String _title(String fileName) =>
      fileName.replaceAll(RegExp(r'\.pdf$', caseSensitive: false), '').trim();

  Future<void> pick() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      allowMultiple: !editing,
      withData: true,
    );
    final picked = [
      for (final f in result?.files ?? const <PlatformFile>[])
        if (f.bytes != null) f,
    ];
    if (picked.isEmpty) return;
    setState(() {
      files = picked;
      error = null;
    });
  }

  Future<void> save() async {
    if (files.isEmpty && !editing) {
      setState(() => error = 'Файли PDF-ро интихоб кунед.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final book = widget.book;
      if (book != null) {
        final f = files.firstOrNull;
        await BookRepo.saveBook(
          _form(
            title: f == null ? book.title : _title(f.name),
            fileName: f?.name,
            bytes: f?.bytes,
          ),
          book: book,
        );
      } else {
        for (final (i, f) in files.indexed) {
          if (mounted) setState(() => progress = '${i + 1} / ${files.length}');
          await BookRepo.saveBook(
            _form(title: _title(f.name), fileName: f.name, bytes: f.bytes),
          );
        }
      }
      if (mounted) Navigator.pop(context, true);
    } on FormatException catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          progress = null;
        });
      }
    }
  }

  BookForm _form({
    required String title,
    String? fileName,
    Uint8List? bytes,
  }) => (
    sectionId: sectionId,
    title: title.isEmpty ? 'Китоб' : title,
    authors: '',
    year: '',
    language: '',
    description: '',
    url: '',
    published: true,
    fileName: fileName,
    bytes: bytes,
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = files.isEmpty
        ? (editing
              ? 'Иваз кардани PDF (ихтиёрӣ)'
              : 'Интихоби PDF (як ё якчанд, то 50 МБ)')
        : files.length == 1
        ? files.first.name
        : '${files.length} файли PDF интихоб шуд';
    return AlertDialog(
      title: Text(editing ? 'Иваз кардани китоб' : 'Китоби нав'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: sectionId,
              // Номи дарози фан дар як сатр бо «…» бурида мешавад.
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Синф · фан'),
              items: [
                for (final s in widget.sections)
                  DropdownMenuItem(
                    value: s.id,
                    child: Text(
                      'Синфи ${s.grade} · ${s.title}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (v) {
                      if (v != null) setState(() => sectionId = v);
                    },
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 52,
              child: OutlinedButton.icon(
                onPressed: busy ? null : pick,
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: Text(label, overflow: TextOverflow.ellipsis),
              ),
            ),
            if (files.length > 1) ...[
              const SizedBox(height: 8),
              for (final f in files.take(6))
                Text(
                  '• ${_title(f.name)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              if (files.length > 6)
                Text(
                  '… ва боз ${files.length - 6}',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
            ],
            if (progress != null) ...[
              const SizedBox(height: 12),
              Text('Бор шуда истодааст: $progress'),
            ],
            if (error != null) ...[
              const SizedBox(height: 10),
              Text(error!, style: TextStyle(color: scheme.error)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context, false),
          child: const Text('Бекор кардан'),
        ),
        FilledButton.icon(
          onPressed: busy ? null : save,
          icon: busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.cloud_upload_rounded),
          label: const Text('Нигоҳ доштан'),
        ),
      ],
    );
  }
}
