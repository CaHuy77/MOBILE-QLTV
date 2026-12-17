class BorrowSlip {
  final int id, bookId, fine;
  final String readerName, bookTitle;
  final DateTime dueDate;
  final bool returned;

  BorrowSlip.fromMap(Map<String, dynamic> m)
      : id = m['id'],
        bookId = m['book_id'],
        fine = m['fine'],
        readerName = m['name'],
        bookTitle = m['title'],
        dueDate = DateTime.parse(m['due_date']),
        returned = m['return_date'] != null;
}
