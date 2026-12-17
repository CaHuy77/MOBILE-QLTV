class Role {
  final int? id;
  final String code;
  final String name;
  final String? description;

  const Role({
    this.id,
    required this.code,
    required this.name,
    this.description,
  });

  factory Role.fromMap(Map<String, dynamic> map) {
    return Role(
      id: map['id'] as int?,
      code: map['code'] as String,
      name: map['name'] as String,
      description: map['description'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'name': name,
      'description': description,
    };
  }

  bool get isAdmin => code == 'ADMIN';
  bool get isLibrarian => code == 'LIBRARIAN';
  bool get isReader => code == 'READER';
}
