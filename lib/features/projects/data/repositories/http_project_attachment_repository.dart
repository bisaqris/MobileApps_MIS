import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:mis_app/core/network/api_endpoints.dart';
import 'package:mis_app/core/network/api_response.dart';
import 'package:mis_app/features/projects/domain/repositories/project_attachment_repository.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

const int _maxAttachmentBytes = 10 * 1024 * 1024;

/// Implementasi HTTP untuk lampiran dokumen proyek.
/// Endpoint:
///   GET    /projects/:projectId/attachments        -> list
///   POST   /projects/:projectId/attachments        -> upload (field: file, max 10 MB)
///   GET    /projects/:projectId/attachments/:id/download  -> unduh biner
///   DELETE /projects/:projectId/attachments/:id    -> hapus
class HttpProjectAttachmentRepository implements ProjectAttachmentRepository {
  final Dio _dio;

  HttpProjectAttachmentRepository({Dio? dio}) : _dio = dio ?? Dio();

  @override
  Future<List<Map<String, dynamic>>> listAttachments(String projectId) async {
    final res = await _dio.get<dynamic>(
      ApiEndpoints.projectAttachments(projectId),
    );
    final data = unwrapApiData(res.data);
    if (data is List) return data.cast<Map<String, dynamic>>();
    return [];
  }

  @override
  Future<void> uploadAttachment({
    required String projectId,
    required Uint8List fileBytes,
    required String fileName,
    required String mimeType,
  }) async {
    if (fileBytes.length > _maxAttachmentBytes) {
      throw Exception('Ukuran file maksimal 10 MB.');
    }
    final allowed = {
      'application/pdf',
      'application/vnd.ms-excel',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'application/msword',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'text/csv',
      'text/plain',
    };
    if (!allowed.contains(mimeType)) {
      throw Exception('Tipe file tidak didukung (PDF/Excel/Word/CSV/TXT).');
    }

    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        fileBytes,
        filename: fileName,
      ),
    });
    try {
      // Jangan set Content-Type manual; Dio akan menambahkan boundary multipart.
      await _dio.post<dynamic>(
        ApiEndpoints.projectAttachments(projectId),
        data: formData,
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal mengunggah lampiran.'),
      );
    }
  }

  @override
  Future<
      ({
        Uint8List bytes,
        String fileName,
        String mimeType,
      })> downloadAttachment(String projectId, String attachmentId) async {
    final res = await _dio.get<dynamic>(
      ApiEndpoints.projectAttachmentDownload(projectId, attachmentId),
      options: Options(responseType: ResponseType.bytes),
    );
    final bytes = res.data;
    final contentDisposition = res.headers.value('content-disposition') ?? '';
    String fileName = attachmentId;
    final m = RegExp(r'filename="([^"]+)"').firstMatch(contentDisposition);
    if (m != null) fileName = m.group(1)!;
    final mime =
        res.headers.value('content-type') ?? 'application/octet-stream';
    return (
      bytes: bytes is Uint8List ? bytes : Uint8List.fromList(bytes.cast<int>()),
      fileName: fileName,
      mimeType: mime,
    );
  }

  @override
  Future<void> deleteAttachment(String projectId, String attachmentId) async {
    try {
      await _dio.delete<dynamic>(
        ApiEndpoints.projectAttachment(projectId, attachmentId),
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal menghapus lampiran.'),
      );
    }
  }

  /// Simpan [bytes] ke perangkat dan buka berkasnya.
  ///
  /// - Mobile/desktop: tulis ke `TemporaryDirectory` lalu `openFile`.
  /// - Web: pakai `file_saver` (unduh ke browser).
  Future<void> saveAndOpen({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    if (kIsWeb) {
      await FileSaver.instance.saveFile(
        name: fileName,
        bytes: bytes,
        mimeType: MimeType.custom,
        customMimeType: mimeType,
      );
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await OpenFilex.open(file.path);
  }

  /// Bagikan [bytes] melalui sistem share.
  Future<void> shareAttachment({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    if (kIsWeb) {
      await saveAndOpen(bytes: bytes, fileName: fileName, mimeType: mimeType);
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    await Share.shareXFiles([XFile(file.path)], subject: fileName);
  }
}
