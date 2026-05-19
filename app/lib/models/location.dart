class FarmLocation {
  final String id;
  final String name;
  final String criadorId;
  final String accessCode;

  FarmLocation({
    required this.id,
    required this.name,
    required this.criadorId,
    required this.accessCode,
  });

  FarmLocation copyWith({String? name}) {
    return FarmLocation(
      id: id,
      name: name ?? this.name,
      criadorId: criadorId,
      accessCode: accessCode,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'criadorId': criadorId,
        'accessCode': accessCode,
      };

  factory FarmLocation.fromJson(Map<String, dynamic> json) => FarmLocation(
        id: json['id'] as String,
        name: json['name'] as String,
        criadorId: json['criadorId'] as String,
        accessCode: json['accessCode'] as String,
      );
}
