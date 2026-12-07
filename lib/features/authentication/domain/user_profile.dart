/// Model profil pengguna terautentikasi.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.avatarInitials,
    required this.createdAt,
  });

  final int id;
  final String fullName;
  final String email;
  final String role;
  final String avatarInitials;
  final DateTime createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: (json['id'] as num?)?.toInt() ?? 0,
        fullName: json['fullName']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        role: json['role']?.toString() ?? 'Staff',
        avatarInitials: json['avatarInitials']?.toString() ?? 'ST',
        createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
            DateTime.now(),
      );
}

/// Hasil respons login/registrasi berisi token JWT dan data pengguna.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.expiresAt,
    required this.user,
  });

  final String token;
  final DateTime expiresAt;
  final UserProfile user;

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        token: json['token']?.toString() ?? '',
        expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '') ??
            DateTime.now().add(const Duration(hours: 24)),
        user: UserProfile.fromJson(
            (json['user'] as Map<String, dynamic>?) ?? const {}),
      );
}
