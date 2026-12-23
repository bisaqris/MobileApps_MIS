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

final projectMembersProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(ApiEndpoints.projectMembers(projectId));
  return _unwrapList(res.data);
});

final projectLinksProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(ApiEndpoints.projectLinks(projectId));
  return _unwrapList(res.data);
});

final projectProgressProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(ApiEndpoints.projectProgress(projectId));
  return _unwrapList(res.data);
});

final projectAttachmentsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(ApiEndpoints.projectAttachments(projectId));
  return _unwrapList(res.data);
});

final projectPaymentsProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(ApiEndpoints.projectPayments(projectId));
  final data = res.data;
  // Normalisasi respons API: bisa berupa list langsung atau {data: ...}
  List<Map<String, dynamic>> listData = [];
  if (data is List) {
    listData = data.cast<Map<String, dynamic>>();
  } else if (data is Map && data['data'] is List) {
    listData = (data['data'] as List).cast<Map<String, dynamic>>();
  }
  // Return map with payments list and summary placeholder
  return {
    'payments': listData,
    'summary': {'contractValue': 0, 'totalPaid': 0, 'restOfBill': 0},
  };
});
