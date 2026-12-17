class PopularBook {
  final int bookId;
  final String title;
  final int borrowCount;

  const PopularBook({
    required this.bookId,
    required this.title,
    required this.borrowCount,
  });

  factory PopularBook.fromMap(Map<String, dynamic> map) {
    return PopularBook(
      bookId: map['book_id'] as int,
      title: map['title'] as String,
      borrowCount: map['borrow_count'] as int,
    );
  }
}
