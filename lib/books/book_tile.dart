// lib/books/book_tile.dart
import 'package:flutter/material.dart';
import '../ui/app_theme.dart';
import '../ui/common.dart';
import 'book_models.dart';
import 'book_repo.dart';

/// Сатри китоб дар рӯйхат.
class BookTile extends StatelessWidget {
  const BookTile({required this.book, this.trailing, super.key});
  final Book book;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final b = book;
    final sub = [
      if (b.info.isNotEmpty) b.info,
      b.hasFile ? 'PDF ${b.sizeText}'.trim() : 'Пайванд',
    ].join(' · ');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: () => showBookSheet(context, b),
        leading: Container(
          width: 42,
          height: 52,
          decoration: BoxDecoration(
            color: Tones.red.bg(context),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            b.hasFile ? Icons.picture_as_pdf_rounded : Icons.link_rounded,
            color: Tones.red.fg(context),
          ),
        ),
        title: Text(
          b.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: b.published
                ? null
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        subtitle: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

/// Маълумоти пурраи китоб ва тугмаҳои «Кушодан» / «Боргирӣ».
Future<void> showBookSheet(BuildContext context, Book b) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.menu_book_rounded,
                    color: Tones.red.fg(sheet),
                    size: 28,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      b.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (b.authors.isNotEmpty) _line(sheet, 'Муаллиф', b.authors),
              if (b.year.isNotEmpty) _line(sheet, 'Сол', b.year),
              if (b.language.isNotEmpty) _line(sheet, 'Забон', b.language),
              _line(
                sheet,
                'Файл',
                b.hasFile ? 'PDF · ${b.sizeText}' : 'Пайванд дар интернет',
              ),
              if (b.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(b.description, style: const TextStyle(height: 1.5)),
              ],
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: () => runAction(sheet, () => BookRepo.open(b)),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text(b.hasFile ? 'Кушодан' : 'Кушодан дар браузер'),
                  ),
                  if (b.hasFile)
                    OutlinedButton.icon(
                      onPressed: () =>
                          runAction(sheet, () => BookRepo.download(b)),
                      icon: const Icon(Icons.download_rounded),
                      label: const Text('Боргирӣ'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

Widget _line(BuildContext context, String label, String value) => Padding(
  padding: const EdgeInsets.only(bottom: 4),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: 90,
        child: Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      Expanded(
        child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ),
    ],
  ),
);
