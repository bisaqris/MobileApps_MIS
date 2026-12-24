import 'dart:typed_data';

/// Kontrak akses lampiran dokumen proyek (backend: ProjectAttachmentsController).
abstract class ProjectAttachmentRepository {
  Future<List<Map<String, dynamic>>> listAttachments(String projectId);

  Future<void> uploadAttachment({
    required String projectId,
    required Uint8List fileBytes,
    required String fileName,
    required String mimeType,
  });

  Future<
      ({
        Uint8List bytes,
        String fileName,
        String mimeType,
      })> downloadAttachment(String projectId, String attachmentId);

  Future<void> deleteAttachment(String projectId, String attachmentId);
}
