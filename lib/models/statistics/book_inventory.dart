class BookInventory {
  final int bookId;
  final String title;
  final String? isbn;
  final bool isActive;

  final int total;
  final int available;
  final int borrowed;
  final int lost;
  final int maintenance;
  final int retired;

  const BookInventory({
    required this.bookId,
    required this.title,
    this.isbn,
    required this.isActive,
    required this.total,
    required this.available,
    required this.borrowed,
    required this.lost,
    required this.maintenance,
    required this.retired,
  });

  factory BookInventory.fromMap(Map<String, dynamic> map) {
    return BookInventory(
      bookId: map['book_id'] as int,
      title: map['title'] as String,
      isbn: map['isbn'] as String?,
      isActive: map['is_active'] == 1,
      total: map['total'] as int,
      available: map['available'] as int,
      borrowed: map['borrowed'] as int,
      lost: map['lost'] as int,
      maintenance: map['maintenance'] as int,
      retired: map['retired'] as int,
    );
  }

  int get currentTotal => total;

  bool get isOutOfStock => available == 0;

  double get availableRate =>
      currentTotal == 0 ? 0.0 : available / currentTotal;

  double get borrowedRate => currentTotal == 0 ? 0.0 : borrowed / currentTotal;
}
