class Animal {
  final String id;
  final String purpose; // 'milk' or 'meat'
  final String gender; // 'macho' or 'fêmea'
  final String breed;
  final String location;
  final int createdAt;

  Animal({
    required this.id,
    required this.purpose,
    required this.gender,
    required this.breed,
    required this.location,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'purpose': purpose,
        'gender': gender,
        'breed': breed,
        'location': location,
        'createdAt': createdAt,
      };

  factory Animal.fromJson(Map<String, dynamic> json) => Animal(
        id: json['id'] as String,
        purpose: json['purpose'] as String,
        gender: json['gender'] as String,
        breed: json['breed'] as String,
        location: json['location'] as String,
        createdAt: json['createdAt'] as int,
      );
}
