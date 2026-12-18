// lib/namuna/namuna_models.dart

/// Навъи файл: Word (.docx, .doc), Excel (.xlsx, .xls) ё PDF.
enum DocKind {
  docx,
  doc,
  xlsx,
  xls,
  pdf;

  /// Ҳамаи навъҳое, ки бор кардан мумкин аст.
  static const extensions = ['docx', 'doc', 'xlsx', 'xls', 'pdf'];

  bool get isExcel => this == xlsx || this == xls;
  bool get isPdf => this == pdf;

  /// Word ва Excel пур карда мешаванд; PDF танҳо хонда мешавад.
  bool get editable => !isPdf;

  /// Пешнамоиш дар барнома (танҳо .docx ва .xlsx).
  bool get canPreview => this == docx || this == xlsx;

  String get label => isPdf
      ? 'PDF'
      : isExcel
      ? 'Excel'
      : 'Word';
  String get extension => name;
  String get mime => switch (this) {
    docx =>
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    doc => 'application/msword',
    xlsx => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    xls => 'application/vnd.ms-excel',
    pdf => 'application/pdf',
  };

  static DocKind parse(Object? value) =>
      DocKind.values.where((k) => k.name == value).firstOrNull ?? docx;

  /// Аз номи файл. Навъи дигар — null.
  static DocKind? fromFileName(String name) {
    final ext = name.split('.').last.toLowerCase();
    return DocKind.values.where((k) => k.name == ext).firstOrNull;
  }
}

DateTime _date(Object? value) =>
    DateTime.tryParse('${value ?? ''}')?.toLocal() ?? DateTime.now();

/// Категорияи намунаҳо (админ месозад).
class DocCategory {
  const DocCategory({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
    required this.sort,
  });
  final String id, title, icon;
  final int color, sort;

  factory DocCategory.fromJson(Map<String, dynamic> j) => DocCategory(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    icon: j['icon'] as String? ?? 'folder',
    color: (j['color'] as num?)?.toInt() ?? 0,
    sort: (j['sort'] as num?)?.toInt() ?? 0,
  );
}

/// Ҳуҷҷати намунавии админ (файли Word/Excel дар Storage).
class DocTemplate {
  const DocTemplate({
    required this.id,
    required this.categoryId,
    required this.title,
    required this.description,
    required this.filePath,
    required this.fileName,
    required this.kind,
    required this.size,
    required this.dueDate,
    required this.published,
    required this.createdAt,
  });
  final String id, categoryId, title, description, filePath, fileName;
  final DocKind kind;
  final int size;
  final DateTime? dueDate;
  final bool published;
  final DateTime createdAt;

  /// «Нав» — дар 7 рӯзи охир илова шудааст.
  bool get isNew => DateTime.now().difference(createdAt).inDays < 7;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        description.toLowerCase().contains(q) ||
        fileName.toLowerCase().contains(q);
  }

  factory DocTemplate.fromJson(Map<String, dynamic> j) => DocTemplate(
    id: j['id'] as String,
    categoryId: j['category_id'] as String,
    title: j['title'] as String? ?? '',
    description: j['description'] as String? ?? '',
    filePath: j['file_path'] as String? ?? '',
    fileName: j['file_name'] as String? ?? 'namuna',
    kind: DocKind.parse(j['kind']),
    size: (j['size'] as num?)?.toInt() ?? 0,
    dueDate: j['due_date'] == null
        ? null
        : DateTime.tryParse('${j['due_date']}'),
    published: j['published'] as bool? ?? true,
    createdAt: _date(j['created_at']),
  );
}

/// Ҳолати ҳуҷҷати омӯзгор.
enum DocStatus {
  sent('Фиристода шуд'),
  seen('Дида шуд');

  const DocStatus(this.label);
  final String label;

  static DocStatus parse(Object? value) => value == 'seen' ? seen : sent;
}

/// Ҳуҷҷати омӯзгор (нусхаи пуркардаи намуна).
class UserDoc {
  const UserDoc({
    required this.id,
    required this.owner,
    required this.ownerName,
    required this.ownerSchool,
    required this.templateId,
    required this.categoryTitle,
    required this.title,
    required this.filePath,
    required this.fileName,
    required this.kind,
    required this.size,
    required this.version,
    required this.status,
    required this.seenAt,
    required this.updatedAt,
  });
  final String id, owner, ownerName, ownerSchool, categoryTitle, title;
  final String? templateId;
  final String filePath, fileName;
  final DocKind kind;
  final int size, version;
  final DocStatus status;
  final DateTime? seenAt;
  final DateTime updatedAt;

  factory UserDoc.fromJson(Map<String, dynamic> j) => UserDoc(
    id: j['id'] as String,
    owner: j['owner'] as String? ?? '',
    ownerName: j['owner_name'] as String? ?? '',
    ownerSchool: j['owner_school'] as String? ?? '',
    templateId: j['template_id'] as String?,
    categoryTitle: j['category_title'] as String? ?? '',
    title: j['title'] as String? ?? 'Ҳуҷҷат',
    filePath: j['file_path'] as String? ?? '',
    fileName: j['file_name'] as String? ?? 'hujjat',
    kind: DocKind.parse(j['kind']),
    size: (j['size'] as num?)?.toInt() ?? 0,
    version: (j['version'] as num?)?.toInt() ?? 1,
    status: DocStatus.parse(j['status']),
    seenAt: j['seen_at'] == null ? null : _date(j['seen_at']),
    updatedAt: _date(j['updated_at']),
  );
}
