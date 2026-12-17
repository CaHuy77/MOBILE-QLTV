class Reader {
  final int? id;
  final String name, phone;

  Reader({this.id, required this.name, required this.phone});

  factory Reader.fromMap(Map<String, dynamic> m) =>
      Reader(id: m['id'], name: m['name'], phone: m['phone']);

  Map<String, dynamic> toMap() => {'id': id, 'name': name, 'phone': phone};
}
