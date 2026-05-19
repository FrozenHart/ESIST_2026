class AppUser {
  final String id;
  final String email;
  final String? password;
  final String role; // 'criador' or 'tecnico'

  AppUser({
    required this.id,
    required this.email,
    this.password,
    required this.role,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'password': password,
        'role': role,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        email: json['email'] as String,
        password: json['password'] as String?,
        role: json['role'] as String,
      );
}
