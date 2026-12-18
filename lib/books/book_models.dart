// lib/books/book_models.dart

/// Фан (бахш) дар дохили синф, масалан «Математика» дар синфи 5.
class BookSection {
  const BookSection({
    required this.id,
    required this.grade,
    required this.title,
    required this.sort,
  });
  final String id, title;
  final int grade, sort;

  factory BookSection.fromJson(Map<String, dynamic> j) => BookSection(
    id: j['id'] as String,
    grade: (j['grade'] as num?)?.toInt() ?? 1,
    title: j['title'] as String? ?? '',
    sort: (j['sort'] as num?)?.toInt() ?? 0,
  );
}

/// Китоби дарсӣ: маълумот ва PDF (дар сервер) ё пайванд.
class Book {
  const Book({
    required this.id,
    required this.sectionId,
    required this.title,
    required this.authors,
    required this.year,
    required this.language,
    required this.description,
    required this.pdfPath,
    required this.pdfName,
    required this.size,
    required this.url,
    required this.published,
    required this.createdAt,
  });
  final String id, sectionId, title, authors, year, language, description;
  final String pdfPath, pdfName, url;
  final int size;
  final bool published;
  final DateTime createdAt;

  bool get hasFile => pdfPath.isNotEmpty;

  String get sizeText => size <= 0
      ? ''
      : size < 1024 * 1024
      ? '${(size / 1024).ceil()} КБ'
      : '${(size / 1024 / 1024).toStringAsFixed(1)} МБ';

  /// Сатри кӯтоҳи маълумот: муаллиф · сол · забон.
  String get info => [
    if (authors.isNotEmpty) authors,
    if (year.isNotEmpty) year,
    if (language.isNotEmpty) language,
  ].join(' · ');

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        authors.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q);
  }

  factory Book.fromJson(Map<String, dynamic> j) => Book(
    id: j['id'] as String,
    sectionId: j['section_id'] as String,
    title: j['title'] as String? ?? '',
    authors: j['authors'] as String? ?? '',
    year: j['year'] as String? ?? '',
    language: j['language'] as String? ?? '',
    description: j['description'] as String? ?? '',
    pdfPath: j['pdf_path'] as String? ?? '',
    pdfName: j['pdf_name'] as String? ?? '',
    size: (j['size'] as num?)?.toInt() ?? 0,
    url: j['url'] as String? ?? '',
    published: j['published'] as bool? ?? true,
    createdAt:
        DateTime.tryParse('${j['created_at'] ?? ''}')?.toLocal() ??
        DateTime.now(),
  );
}
