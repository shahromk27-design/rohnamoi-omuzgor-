// lib/books/books_page.dart
import 'package:flutter/material.dart';
import '../ui/app_theme.dart';
import '../ui/common.dart';
import 'book_models.dart';
import 'book_repo.dart';
import 'book_tile.dart';

/// Рангҳои синфҳо (ибтидоӣ, миёна, болоӣ).
Tone gradeTone(int grade) => grade <= 4
    ? Tones.teal
    : grade <= 9
    ? Tones.blue
    : Tones.purple;

/// «Китобҳои дарсӣ»: синфҳои 1–11.
class BooksPage extends StatelessWidget {
  const BooksPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Китобҳои дарсӣ')),
    body: _BooksData(
      builder: (context, sections, books) {
        int countFor(int grade) {
          final ids = {
            for (final s in sections)
              if (s.grade == grade) s.id,
          };
          return books.where((b) => ids.contains(b.sectionId)).length;
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: 11,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                mainAxisExtent: 120,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemBuilder: (context, i) {
                final grade = i + 1;
                final tone = gradeTone(grade);
                final n = countFor(grade);
                return Material(
                  color: tone.bg(context),
                  borderRadius: BorderRadius.circular(18),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => GradeBooksPage(grade: grade),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$grade',
                            style: TextStyle(
                              fontSize: 34,
                              fontWeight: FontWeight.w900,
                              color: tone.fg(context),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Синфи $grade',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: tone.fg(context),
                            ),
                          ),
                          Text(
                            n == 0 ? 'ҳоло китоб нест' : '$n китоб',
                            style: TextStyle(
                              fontSize: 12,
                              color: tone.fg(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    ),
  );
}

/// Китобҳои як синф: танҳо номи фанҳо. Пахш — китоб фавран кушода мешавад.
class GradeBooksPage extends StatefulWidget {
  const GradeBooksPage({required this.grade, super.key});
  final int grade;
  @override
  State<GradeBooksPage> createState() => _GradeBooksPageState();
}

class _GradeBooksPageState extends State<GradeBooksPage> {
  /// Фане, ки китобаш ҳозир кушода мешавад (барои нишони интизорӣ).
  String? opening;

  Future<void> openSection(BookSection s, List<Book> books) async {
    if (books.isEmpty) {
      message(context, 'Китоби «${s.title}» ҳоло нест.');
      return;
    }
    if (books.length > 1) {
      await showModalBottomSheet<void>(
        context: context,
        builder: (sheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            children: [for (final b in books) BookTile(book: b)],
          ),
        ),
      );
      return;
    }
    if (opening != null) return;
    final book = books.first;
    if (!BookRepo.isCached(book)) {
      message(context, '«${s.title}» боргирӣ мешавад… Бори аввал каме вақт мегирад.');
    }
    setState(() => opening = s.id);
    await runAction(context, () => BookRepo.open(book));
    if (mounted) setState(() => opening = null);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Синфи ${widget.grade} · китобҳо')),
    body: _BooksData(
      builder: (context, allSections, allBooks) {
        final sections = [
          for (final s in allSections)
            if (s.grade == widget.grade) s,
        ];
        List<Book> booksOf(BookSection s) => [
          for (final b in allBooks)
            if (b.sectionId == s.id) b,
        ];
        if (sections.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'Ҳоло китоб нест. Маъмурият онҳоро ба наздикӣ илова мекунад.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final tone = gradeTone(widget.grade);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: sections.length,
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 240,
                mainAxisExtent: 150,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
              ),
              itemBuilder: (context, i) {
                final s = sections[i];
                final books = booksOf(s);
                final empty = books.isEmpty;
                final busy = opening == s.id;
                final scheme = Theme.of(context).colorScheme;
                return Material(
                  color: empty ? scheme.surfaceContainerHighest : scheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => openSection(s, books),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: tone.bg(context),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: busy
                                ? Padding(
                                    padding: const EdgeInsets.all(13),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: tone.fg(context),
                                    ),
                                  )
                                : Icon(
                                    Icons.menu_book_rounded,
                                    color: tone.fg(context),
                                  ),
                          ),
                          const Spacer(),
                          Text(
                            s.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: empty ? scheme.onSurfaceVariant : null,
                            ),
                          ),
                          if (empty)
                            Text(
                              'ба наздикӣ',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    ),
  );
}

/// Фанҳо ва китобҳо аз сервер (Realtime). Китобҳои пинҳон нишон дода намешаванд.
class _BooksData extends StatefulWidget {
  const _BooksData({required this.builder});
  final Widget Function(BuildContext, List<BookSection>, List<Book>) builder;
  @override
  State<_BooksData> createState() => _BooksDataState();
}

class _BooksDataState extends State<_BooksData> {
  // Як бор сохта мешаванд — ҳангоми ҷустуҷӯ аз нав пайваст намешаванд.
  final sectionsStream = BookRepo.watchSections();
  final booksStream = BookRepo.watchBooks();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<BookSection>>(
    stream: sectionsStream,
    builder: (context, s) => StreamBuilder<List<Book>>(
      stream: booksStream,
      builder: (context, b) {
        if (s.hasError || b.hasError) {
          return const Center(child: Text('Пайваст нашуд. Интернетро санҷед.'));
        }
        final sections = s.data;
        final books = b.data;
        if (sections == null || books == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return widget.builder(context, sections, [
          for (final x in books)
            if (x.published) x,
        ]);
      },
    ),
  );
}
