class Author {
  final int? id;
  final String name;
  final String? biography;

  const Author({this.id, required this.name, this.biography});

  factory Author.fromMap(Map<String, dynamic> map) {
    return Author(
      id: map['id'] as int?,
      name: map['name'] as String,
      biography: map['biography'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {if (id != null) 'id': id, 'name': name, 'biography': biography};
  }
}
