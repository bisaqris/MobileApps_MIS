import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';
import 'client_model.dart';

class HttpClientRepository implements ClientRepository {
  HttpClientRepository({required this.dio});

  final Dio dio;

  @override
  Future<List<Client>> fetchClients({String query = ''}) async {
    try {
      final response = await dio.get<dynamic>(ApiEndpoints.clients);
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
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memuat data client.',
      ));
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
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menambah client.',
      ));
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
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal mengubah client.',
      ));
    }
  }

  @override
  Future<void> deleteClient(String id) async {
    try {
      await dio.delete('${ApiEndpoints.clients}/$id');
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal menghapus client.',
      ));
    }
  }

  @override
  Future<int> importClients(List<Map<String, dynamic>> items) async {
    try {
      final response = await dio.post<dynamic>(
        ApiEndpoints.clientsImport,
        data: {'items': items},
      );
      final raw = unwrapApiData(response.data);
      if (raw is Map) {
        final imported = raw['imported'];
        if (imported is num) return imported.toInt();
      }
      return items.length;
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal mengimpor client.',
      ));
    }
  }
}
