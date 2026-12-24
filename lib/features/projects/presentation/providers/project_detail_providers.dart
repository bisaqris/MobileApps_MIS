import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/http_project_attachment_repository.dart';

List<Map<String, dynamic>> _unwrapList(dynamic data) {
  if (data is List) {
    return data.cast<Map<String, dynamic>>();
  }
  if (data is Map && data['data'] is List) {
    return (data['data'] as List).cast<Map<String, dynamic>>();
  }
  return [];
}

Map<String, dynamic>? _unwrapMap(dynamic data) {
  final raw = unwrapApiData(data);
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return null;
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
    ApiEndpoints.quotationsByProject(projectId),
  );
  return _unwrapList(res.data);
});

final projectInvoicesProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, projectId) async {
  final dio = ref.watch(dioProvider);
  final res = await dio.get<dynamic>(
    ApiEndpoints.invoicesByProject(projectId),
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
  final res =
      await dio.get<dynamic>(ApiEndpoints.projectAttachments(projectId));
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
  final summary = (data is Map && data['summary'] is Map)
      ? Map<String, dynamic>.from(data['summary'] as Map)
      : <String, dynamic>{
          'contractValue': 0,
          'totalPaid': 0,
          'restOfBill': 0,
        };
  return {
    'payments': listData,
    'summary': summary,
  };
});

/// Controller untuk CRUD Task pada proyek (dipakai tab Production Task).
class TaskController {
  TaskController(this._ref);
  final Ref _ref;

  Future<void> createTask(
      String projectId, Map<String, dynamic> payload) async {
    final dio = _ref.read(dioProvider);
    final res = await dio.post<dynamic>(
      ApiEndpoints.projectTasks(projectId),
      data: payload,
    );
    _ref.invalidate(projectTasksProvider(projectId));
    _unwrapMap(res.data);
  }

  Future<void> updateTask(
      String projectId, String taskId, Map<String, dynamic> payload) async {
    final dio = _ref.read(dioProvider);
    await dio.patch<dynamic>(
      ApiEndpoints.taskById(taskId),
      data: payload,
    );
    _ref.invalidate(projectTasksProvider(projectId));
  }

  Future<void> updateProgress(
      String projectId, String taskId, int progress) async {
    final dio = _ref.read(dioProvider);
    await dio.patch<dynamic>(
      ApiEndpoints.taskProgress(taskId),
      data: {'progress': progress},
    );
    _ref.invalidate(projectTasksProvider(projectId));
  }

  Future<void> deleteTask(String projectId, String taskId) async {
    final dio = _ref.read(dioProvider);
    await dio.delete<dynamic>(ApiEndpoints.taskById(taskId));
    _ref.invalidate(projectTasksProvider(projectId));
  }
}

final taskControllerProvider = Provider<TaskController>((ref) {
  return TaskController(ref);
});

final projectAttachmentRepositoryProvider = Provider<HttpProjectAttachmentRepository>((ref) {
  return HttpProjectAttachmentRepository(dio: ref.watch(dioProvider));
});

class AttachmentController {
  AttachmentController(this._ref);
  final Ref _ref;

  Future<void> upload(String projectId, {required Uint8List fileBytes, required String fileName, required String mimeType}) async {
    final repo = _ref.read(projectAttachmentRepositoryProvider);
    await repo.uploadAttachment(projectId: projectId, fileBytes: fileBytes, fileName: fileName, mimeType: mimeType);
    _ref.invalidate(projectAttachmentsProvider(projectId));
  }

  Future<void> delete(String projectId, String attachmentId) async {
    final repo = _ref.read(projectAttachmentRepositoryProvider);
    await repo.deleteAttachment(projectId, attachmentId);
    _ref.invalidate(projectAttachmentsProvider(projectId));
  }

  Future<void> downloadAndOpen(String projectId, String attachmentId) async {
    final repo = _ref.read(projectAttachmentRepositoryProvider);
    final res = await repo.downloadAttachment(projectId, attachmentId);
    await repo.saveAndOpen(bytes: res.bytes, fileName: res.fileName, mimeType: res.mimeType);
  }
}

final attachmentControllerProvider = Provider<AttachmentController>((ref) => AttachmentController(ref));

class ProjectMemberController {
  ProjectMemberController(this._ref);
  final Ref _ref;
  Future<void> add(String projectId, String userId) async {
    final dio = _ref.read(dioProvider);
    await dio.post<dynamic>(ApiEndpoints.projectMembers(projectId), data: {'userId': userId});
    _ref.invalidate(projectMembersProvider(projectId));
  }
  Future<void> remove(String projectId, String userId) async {
    final dio = _ref.read(dioProvider);
    await dio.delete<dynamic>(ApiEndpoints.projectMember(projectId, userId));
    _ref.invalidate(projectMembersProvider(projectId));
  }
}
final projectMemberControllerProvider = Provider<ProjectMemberController>((ref) => ProjectMemberController(ref));

class ProjectLinkController {
  ProjectLinkController(this._ref);
  final Ref _ref;
  Future<void> create(String projectId, Map<String, dynamic> payload) async {
    final dio = _ref.read(dioProvider);
    await dio.post<dynamic>(ApiEndpoints.projectLinks(projectId), data: payload);
    _ref.invalidate(projectLinksProvider(projectId));
  }
  Future<void> update(String projectId, String linkId, Map<String, dynamic> payload) async {
    final dio = _ref.read(dioProvider);
    await dio.patch<dynamic>(ApiEndpoints.projectLink(projectId, linkId), data: payload);
    _ref.invalidate(projectLinksProvider(projectId));
  }
  Future<void> delete(String projectId, String linkId) async {
    final dio = _ref.read(dioProvider);
    await dio.delete<dynamic>(ApiEndpoints.projectLink(projectId, linkId));
    _ref.invalidate(projectLinksProvider(projectId));
  }
}
final projectLinkControllerProvider = Provider<ProjectLinkController>((ref) => ProjectLinkController(ref));

class ProjectProgressController {
  ProjectProgressController(this._ref);
  final Ref _ref;
  Future<void> create(String projectId, Map<String, dynamic> payload) async {
    final dio = _ref.read(dioProvider);
    await dio.post<dynamic>(ApiEndpoints.projectProgress(projectId), data: payload);
    _ref.invalidate(projectProgressProvider(projectId));
  }
  Future<void> update(String projectId, String progressId, Map<String, dynamic> payload) async {
    final dio = _ref.read(dioProvider);
    await dio.patch<dynamic>(ApiEndpoints.projectProgressById(projectId, progressId), data: payload);
    _ref.invalidate(projectProgressProvider(projectId));
  }
  Future<void> delete(String projectId, String progressId) async {
    final dio = _ref.read(dioProvider);
    await dio.delete<dynamic>(ApiEndpoints.projectProgressById(projectId, progressId));
    _ref.invalidate(projectProgressProvider(projectId));
  }
}
final projectProgressControllerProvider = Provider<ProjectProgressController>((ref) => ProjectProgressController(ref));


