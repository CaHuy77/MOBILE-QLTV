class Book {
  final int? id;
  final String title, author;
  final int total, available;

  Book({this.id, required this.title, required this.author,
      required this.total, required this.available});

  factory Book.fromMap(Map<String, dynamic> m) => Book(
      id: m['id'], title: m['title'], author: m['author'],
      total: m['total'], available: m['available']);

  Map<String, dynamic> toMap() => {
        'id': id, 'title': title, 'author': author,
        'total': total, 'available': available,
      };
}
