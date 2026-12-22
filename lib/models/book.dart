class Book {
  final int? id;
  final String title;
  final String? isbn;
  final String? categoryName;
  final String? publisherName;
  final int? publicationYear;
  final int? pageCount;
  final String? description;
  final String language;
  final bool isActive;
  final List<String> authors;

  final int total;
  final int available;
  final int borrowed;

  const Book({
    this.id,
    required this.title,
    this.isbn,
    this.categoryName,
    this.publisherName,
    this.publicationYear,
    this.pageCount,
    this.description,
    this.language = 'vi',
    this.isActive = true,
    this.authors = const [],
    this.total = 0,
    this.available = 0,
    this.borrowed = 0,
  });

  String get author {
    if (authors.isEmpty) return 'Chưa cập nhật tác giả';
    return authors.join(', ');
  }

  factory Book.fromMap(Map<String, dynamic> map) {
    final authorString = map['authors'] as String? ?? '';

    return Book(
      id: map['id'] as int?,
      title: map['title'] as String? ?? '',
      isbn: map['isbn'] as String?,
      categoryName: map['category_name'] as String?,
      publisherName: map['publisher_name'] as String?,
      publicationYear: map['publication_year'] as int?,
      pageCount: map['page_count'] as int?,
      description: map['description'] as String?,
      language: map['language'] as String? ?? 'vi',
      isActive: (map['is_active'] as int? ?? 1) == 1,
      authors: authorString.isEmpty
          ? []
          : authorString
              .split('|||')
              .where((e) => e.trim().isNotEmpty)
              .toList(),
      total: map['total'] as int? ?? 0,
      available: map['available'] as int? ?? 0,
      borrowed: map['borrowed'] as int? ?? 0,
    );
  }
}