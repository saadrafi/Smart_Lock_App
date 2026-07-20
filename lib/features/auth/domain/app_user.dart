/// The authenticated user, mirroring the backend `UserResponse` schema.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.isVerified,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String email;
  final bool isVerified;
  final DateTime createdAt;

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      isVerified: json['is_verified'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
