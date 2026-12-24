import 'package:equatable/equatable.dart';

import 'package:mis_app/features/auth/domain/entities/user.dart';

/// Akun pengguna untuk fitur Manajemen Pengguna (Users Management).
///
/// Reuse `UserRole` dari fitur auth agar enum role tetap satu sumber kebenaran.
class UserAccount extends Equatable {
  const UserAccount({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final bool isActive;

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    final rawActive = json['isActive'];
    final bool isActive;
    if (rawActive is bool) {
      isActive = rawActive;
    } else if (rawActive == null) {
      isActive = true;
    } else {
      final v = rawActive.toString().trim().toLowerCase();
      isActive = !(v == 'false' || v == '0');
    }
    return UserAccount(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      role: UserRole.fromString(json['role']?.toString()),
      isActive: isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role.name,
        'isActive': isActive,
      };

  UserAccount copyWith({
    String? id,
    String? name,
    String? email,
    UserRole? role,
    bool? isActive,
  }) {
    return UserAccount(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, email, role, isActive];
}
