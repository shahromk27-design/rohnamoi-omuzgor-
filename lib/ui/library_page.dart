// lib/ui/library_page.dart
import 'package:flutter/material.dart';
import '../content/textbooks.dart';
import '../data.dart';
import 'common.dart';
import 'editor_page.dart';

/// Китобхонаи синфҳои 1–11: интихоби синф, фанҳо ва китобҳои иловашуда (PDF).
class LibraryPage extends StatefulWidget {
  const LibraryPage(this.store, this.section, {super.key});
  final Workspace store;
  final Section section;
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  int grade = 1;

  List<Record> booksFor(String subject) => widget.store.records
      .where(
        (r) =>
            r.section == 25 &&
            r.fields['Синф']?.trim() == '$grade' &&
            (r.fields['Фан'] ?? '').trim().toLowerCase() ==
                subject.toLowerCase(),
      )
      .toList();

  Future<void> addBook(String subject) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditorPage(
          widget.store,
          widget.section,
          initialFields: {'Синф': '$grade', 'Фан': subject, 'Забон': 'тоҷикӣ'},
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> openBook(Record book) => runAction(context, () async {
    final uri = Uri.tryParse(book.fields['Пайванди PDF']?.trim() ?? '');
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException(
        'Барои ин китоб пайванди HTTPS ба PDF ворид нашудааст.',
      );
    }
    await openLink(uri);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Китобҳои дарсӣ 1–11')),
    body: CenteredList(
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Синфро интихоб кунед. Барои ҳар фан пайванди PDF-и китобро аз '
                'китобхонаи расмӣ илова кунед, баъд он аз ҳамин ҷо дар компютер ва телефон кушода мешавад.',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var g = 1; g <= 11; g++)
                    ChoiceChip(
                      label: Text('$g'),
                      selected: grade == g,
                      onSelected: (_) => setState(() => grade = g),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => runAction(
                  context,
                  () => openLink(Uri.parse(officialLibrary)),
                ),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Китобхонаи расмии Вазорати маориф'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        heading('Синфи $grade'),
        const SizedBox(height: 8),
        for (final subject in subjectsFor(grade))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                key: ValueKey('$grade-$subject'),
                leading: Icon(Icons.menu_book, color: accent(context)),
                title: Text(subject),
                subtitle: Text('${booksFor(subject).length} китоб'),
                children: [
                  for (final book in booksFor(subject))
                    ListTile(
                      leading: const Icon(Icons.picture_as_pdf_outlined),
                      title: Text(book.title),
                      subtitle: Text(
                        [
                          book.fields['Муаллиф'] ?? '',
                          book.fields['Соли нашр'] ?? '',
                        ].where((s) => s.trim().isNotEmpty).join(' · '),
                      ),
                      onTap: () => openBook(book),
                    ),
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: const Text('Илова кардани китоб'),
                    onTap: () => addBook(subject),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}
