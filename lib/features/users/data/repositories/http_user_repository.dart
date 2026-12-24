import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/user_repository.dart';

class HttpUserRepository implements UserRepository {
  HttpUserRepository({required this.dio});

  final Dio dio;

  List<UserAccount> _toUserList(dynamic body) {
    final data = unwrapApiData(body);
    if (data is! List) {
      throw Exception('Format daftar pengguna tidak valid.');
    }
    return data
        .map((e) => UserAccount.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  UserAccount _toUser(dynamic body) {
    final data = unwrapApiData(body);
    if (data is! Map<String, dynamic>) {
      throw Exception('Format data pengguna tidak valid.');
    }
    return UserAccount.fromJson(data);
  }

  @override
  Future<List<UserAccount>> fetchUsers() async {
    try {
      final response = await dio.get<dynamic>(ApiEndpoints.users);
      return _toUserList(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat daftar pengguna.'),
      );
    }
  }

  @override
  Future<List<UserAccount>> fetchProjectManagers() async {
    try {
      final response = await dio.get<dynamic>(ApiEndpoints.projectManagers);
      return _toUserList(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e,
            fallback: 'Gagal memuat daftar project manager.'),
      );
    }
  }

  @override
  Future<List<UserAccount>> fetchProductionTeam() async {
    try {
      final response = await dio.get<dynamic>(ApiEndpoints.productionTeam);
      return _toUserList(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e,
            fallback: 'Gagal memuat daftar tim produksi.'),
      );
    }
  }

  @override
  Future<UserAccount> createUser(UserAccount user,
      {required String password}) async {
    try {
      final response = await dio.post<dynamic>(
        ApiEndpoints.users,
        data: {
          'name': user.name.trim(),
          'email': user.email.trim(),
          'password': password,
          'role': user.role.name,
        },
      );
      return _toUser(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal membuat akun pengguna.'),
      );
    }
  }

  @override
  Future<UserAccount> updateUser(String id, UserAccount user) async {
    try {
      final response = await dio.patch<dynamic>(
        '${ApiEndpoints.users}/$id',
        data: {
          'name': user.name.trim(),
          'role': user.role.name,
          'isActive': user.isActive,
        },
      );
      return _toUser(response.data);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memperbarui akun pengguna.'),
      );
    }
  }
}
