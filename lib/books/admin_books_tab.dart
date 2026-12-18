// lib/books/admin_books_tab.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../content/textbooks.dart';
import '../ui/common.dart';
import '../ui/dialogs.dart';
import 'admin_book_dialog.dart';
import 'book_models.dart';
import 'book_repo.dart';
import 'book_tile.dart';
import 'books_page.dart';

/// Ҷадвали «Китобҳо» дар Панели идора: синф → фанҳо → китобҳо.
class AdminBooksTab extends StatefulWidget {
  const AdminBooksTab({super.key});
  @override
  State<AdminBooksTab> createState() => _AdminBooksTabState();
}

class _AdminBooksTabState extends State<AdminBooksTab> {
  int grade = 1;
  List<BookSection> allSections = const [];
  List<Book> allBooks = const [];
  final subs = <StreamSubscription<Object?>>[];

  @override
  void initState() {
    super.initState();
    subs
      ..add(
        BookRepo.watchSections().listen(
          (v) => setState(() => allSections = v),
          onError: (Object _) {},
        ),
      )
      ..add(
        BookRepo.watchBooks().listen(
          (v) => setState(() => allBooks = v),
          onError: (Object _) {},
        ),
      );
  }

  @override
  void dispose() {
    for (final s in subs) {
      s.cancel();
    }
    super.dispose();
  }

  List<BookSection> get sections => [
    for (final s in allSections)
      if (s.grade == grade) s,
  ];

  List<Book> booksOf(BookSection s) => [
    for (final b in allBooks)
      if (b.sectionId == s.id) b,
  ];

  Future<void> addSection() async {
    final name = await ask(context, 'Фани нав · синфи $grade', 'Номи фан');
    if (name == null || name.trim().isEmpty || !mounted) return;
    await runAction(
      context,
      () => BookRepo.saveSection(
        grade: grade,
        title: name,
        sort: sections.length + 1,
      ),
    );
  }

  Future<void> addStandard() async {
    final existing = {for (final s in sections) s.title.toLowerCase()};
    final missing = [
      for (final t in subjectsFor(grade))
        if (!existing.contains(t.toLowerCase())) t,
    ];
    if (missing.isEmpty) {
      message(context, 'Ҳамаи фанҳои стандартӣ аллакай ҳастанд.');
      return;
    }
    await runAction(
      context,
      () => BookRepo.addSections(grade, missing, sections.length + 1),
    );
  }

  Future<void> sectionMenu(BookSection s) async {
    final choice = await showModalBottomSheet<int>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('Иваз кардани ном'),
              onTap: () => Navigator.pop(sheet, 0),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Нест кардани фан'),
              onTap: () => Navigator.pop(sheet, 1),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 0) {
      final name = await ask(context, 'Номи фан', 'Ном', initial: s.title);
      if (name == null || name.trim().isEmpty || !mounted) return;
      await runAction(
        context,
        () => BookRepo.saveSection(
          id: s.id,
          grade: s.grade,
          title: name,
          sort: s.sort,
        ),
      );
    } else {
      final n = booksOf(s).length;
      final ok = await confirm(
        context,
        'Нест кардани фан',
        n == 0
            ? '«${s.title}» нест карда мешавад.'
            : '«${s.title}» ва $n китоби он нест карда мешаванд.',
      );
      if (ok && mounted) {
        await runAction(context, () => BookRepo.deleteSection(s.id));
      }
    }
  }

  Future<void> addBook(BookSection s) async {
    final ok = await showBookDialog(
      context,
      sections: sections,
      sectionId: s.id,
    );
    if (ok && mounted) message(context, 'Китоб илова шуд.');
  }

  Future<void> editBook(Book b) =>
      showBookDialog(context, sections: sections, sectionId: b.sectionId, book: b);

  Future<void> deleteBook(Book b) async {
    final ok = await confirm(
      context,
      'Нест кардани китоб',
      '«${b.title}» барои ҳама нест карда мешавад.',
    );
    if (ok && mounted) await runAction(context, () => BookRepo.deleteBook(b));
  }

  @override
  Widget build(BuildContext context) {
    final list = sections;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var g = 1; g <= 11; g++)
              ChoiceChip(
                label: Text('$g'),
                selected: grade == g,
                selectedColor: gradeTone(g).bg(context),
                onSelected: (_) => setState(() => grade = g),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'Синфи $grade · ${list.length} фан',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton.icon(
              onPressed: addStandard,
              icon: const Icon(Icons.playlist_add_rounded),
              label: const Text('Фанҳои стандартӣ'),
            ),
            const SizedBox(width: 6),
            FilledButton.icon(
              onPressed: addSection,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Фани нав'),
            ),
          ],
        ),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Барои ин синф ҳоло фан нест. «Фанҳои стандартӣ»-ро пахш кунед ё «Фани нав» созед.',
              textAlign: TextAlign.center,
            ),
          ),
        for (final s in list) ...[
          Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${s.title} · ${booksOf(s).length}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Китоби нав',
                  onPressed: () => addBook(s),
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
                IconButton(
                  tooltip: 'Танзими фан',
                  onPressed: () => sectionMenu(s),
                  icon: const Icon(Icons.more_horiz_rounded),
                ),
              ],
            ),
          ),
          for (final b in booksOf(s))
            BookTile(
              book: b,
              trailing: PopupMenuButton<int>(
                tooltip: 'Амалҳо',
                onSelected: (v) {
                  if (v == 0) {
                    editBook(b);
                  } else {
                    deleteBook(b);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 0, child: Text('Иваз кардан (фан ё PDF)')),
                  PopupMenuItem(value: 1, child: Text('Нест кардан')),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
