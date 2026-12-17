class Book {
  final int? id;

  final String? isbn;
  final String title;

  final int? categoryId;
  final int? publisherId;

  final int? publicationYear;

  final String? description;
  final String? coverPath;
  final String? language;

  final int? pageCount;

  final bool isActive;

  final DateTime? createdAt;
  final DateTime? updatedAt;

  const Book({
    this.id,
    this.isbn,
    required this.title,
    this.categoryId,
    this.publisherId,
    this.publicationYear,
    this.description,
    this.coverPath,
    this.language = 'vi',
    this.pageCount,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] as int?,
      isbn: map['isbn'] as String?,
      title: map['title'] as String,
      categoryId: map['category_id'] as int?,
      publisherId: map['publisher_id'] as int?,
      publicationYear: map['publication_year'] as int?,
      description: map['description'] as String?,
      coverPath: map['cover_path'] as String?,
      language: map['language'] as String?,
      pageCount: map['page_count'] as int?,
      isActive: map['is_active'] == 1,
      createdAt: _parseDate(map['created_at']),
      updatedAt: _parseDate(map['updated_at']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    final text = value as String;

    final sqliteFormat = RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}$');

    return DateTime.parse(sqliteFormat.hasMatch(text) ? '${text}Z' : text);
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'isbn': isbn,
      'title': title,
      'category_id': categoryId,
      'publisher_id': publisherId,
      'publication_year': publicationYear,
      'description': description,
      'cover_path': coverPath,
      'language': language,
      'page_count': pageCount,
      'is_active': isActive ? 1 : 0,
      if (createdAt != null) 'created_at': createdAt!.toUtc().toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toUtc().toIso8601String(),
    };
  }

  bool get isInactive => !isActive;
}
