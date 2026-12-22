import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';

List<Map<String, dynamic>> _unwrapList(dynamic data) {
  if (data is List) {
    return data.cast<Map<String, dynamic>>();
  }
  if (data is Map && data['data'] is List) {
    return (data['data'] as List).cast<Map<String, dynamic>>();
  }
  return [];
}

final projectCostsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>('/production-costs/project/$projectId');
  return _unwrapList(res.data);
});

final projectTasksProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(ApiEndpoints.projectTasks(projectId));
  return _unwrapList(res.data);
});

final projectQuotationsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(
    '/quotations',
    queryParameters: {'projectId': projectId},
  );
  return _unwrapList(res.data);
});

final projectInvoicesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(
    '/invoices',
    queryParameters: {'projectId': projectId},
  );
  return _unwrapList(res.data);
});
