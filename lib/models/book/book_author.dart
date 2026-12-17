class BookAuthor {
  final int bookId;
  final int authorId;

  const BookAuthor({required this.bookId, required this.authorId});

  factory BookAuthor.fromMap(Map<String, dynamic> map) {
    return BookAuthor(
      bookId: map['book_id'] as int,
      authorId: map['author_id'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {'book_id': bookId, 'author_id': authorId};
  }
}
