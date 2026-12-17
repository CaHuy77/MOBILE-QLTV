class Publisher {
  final int? id;
  final String name;
  final String? address;
  final String? phone;
  final String? email;

  const Publisher({
    this.id,
    required this.name,
    this.address,
    this.phone,
    this.email,
  });

  factory Publisher.fromMap(Map<String, dynamic> map) {
    return Publisher(
      id: map['id'] as int?,
      name: map['name'] as String,
      address: map['address'] as String?,
      phone: map['phone'] as String?,
      email: map['email'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'address': address,
      'phone': phone,
      'email': email,
    };
  }
}
