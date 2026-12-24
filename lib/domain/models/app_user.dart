class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.username,
    required this.role,
    this.email,
    this.provider = 'password',
  });

  final int id;
  final String fullName;
  final String username;
  final String role;
  final String? email;
  final String provider;

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as int,
      fullName: json['full_name'] as String,
      username: json['username'] as String,
      role: json['role'] as String,
      email: json['email'] as String?,
      provider: (json['provider'] as String?) ?? 'password',
    );
  }
}
