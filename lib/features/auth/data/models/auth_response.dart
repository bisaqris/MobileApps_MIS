import '../../domain/entities/user.dart';

class AuthResponse {
  const AuthResponse({
    required this.accessToken,
    required this.user,
    this.refreshToken = '',
  });

  final String accessToken;
  final String refreshToken;
  final User user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    final token = (json['accessToken'] ??
            json['access_token'] ??
            json['token'] ??
            '')
        .toString();
    final refresh =
        (json['refreshToken'] ?? json['refresh_token'] ?? '').toString();
    final userJson = json['user'] as Map<String, dynamic>? ?? const {};

    return AuthResponse(
      accessToken: token,
      refreshToken: refresh,
      user: User.fromJson(userJson),
    );
  }
}
