import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';
import 'client_model.dart';

class HttpClientRepository implements ClientRepository {
  HttpClientRepository({required this.dio});

  final Dio dio;

  @override
  Future<List<Client>> fetchClients({String query = ''}) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.clients,
        queryParameters: query.trim().isNotEmpty ? {'search': query.trim()} : null,
      );
      final data = response.data;
      List<dynamic> rawList = [];
      if (data is List) {
        rawList = data;
      } else if (data is Map && data['data'] is List) {
        rawList = data['data'] as List;
      }
      return rawList
          .map((e) => ClientModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception(
          'Gagal memuat data client: ${e.response?.statusMessage ?? e.message}');
    }
  }

  @override
  Future<void> createClient(Client client) async {
    try {
      final model = ClientModel(
        id: client.id,
        name: client.name,
        email: client.email,
        phone: client.phone,
        companyId: client.companyId,
        address: client.address,
      );
      await dio.post(ApiEndpoints.clients, data: model.toPayload());
    } on DioException catch (e) {
      throw Exception(
          'Gagal menambah client: ${e.response?.data ?? e.message}');
    }
  }

  @override
  Future<void> updateClient(Client client) async {
    try {
      final model = ClientModel(
        id: client.id,
        name: client.name,
        email: client.email,
        phone: client.phone,
        companyId: client.companyId,
        address: client.address,
      );
      await dio.patch('${ApiEndpoints.clients}/${client.id}',
          data: model.toPayload());
    } on DioException catch (e) {
      throw Exception(
          'Gagal mengubah client: ${e.response?.data ?? e.message}');
    }
  }

  @override
  Future<void> deleteClient(String id) async {
    try {
      await dio.delete('${ApiEndpoints.clients}/$id');
    } on DioException catch (e) {
      throw Exception(
          'Gagal menghapus client: ${e.response?.data ?? e.message}');
    }
  }
}
