import 'package:equatable/equatable.dart';

enum UserRole {
  director('Direktur'),
  finance('Keuangan'),
  sales('Penjualan'),
  projectManager('Manajer Proyek'),
  production('Produksi');

  const UserRole(this.label);
  final String label;

  static UserRole fromString(String? raw) {
    final normalized = (raw ?? '').trim().toUpperCase().replaceAll(' ', '_');
    return switch (normalized) {
      'DIRECTOR' || 'DIREKTUR' => UserRole.director,
      'FINANCE' => UserRole.finance,
      'SALES' => UserRole.sales,
      'PM' || 'PROJECT_MANAGER' || 'PROJECTMANAGER' => UserRole.projectManager,
      'PRODUCTION' || 'PRODUCTION_TEAM' || 'PRODUKSI' => UserRole.production,
      _ => UserRole.production,
    };
  }
}

class User extends Equatable {
  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.avatarUrl,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final String? avatarUrl;

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return '?';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[1].isNotEmpty) {
      return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed
        .substring(0, trimmed.length >= 2 ? 2 : trimmed.length)
        .toUpperCase();
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      role: UserRole.fromString(json['role'] as String?),
      avatarUrl: (json['avatar_url'] ?? json['avatarUrl']) as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
        'avatar_url': avatarUrl,
      };

  @override
  List<Object?> get props => [id, name, email, role, avatarUrl];
}
