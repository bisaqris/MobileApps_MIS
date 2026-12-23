import '../entities/project.dart';

abstract interface class ProjectRepository {
  Future<List<Project>> fetchProjects({String query = ''});
  Future<Project> getProjectById(String id);
  Future<void> createProject(Project project);

  /// [statusOnly] dipakai untuk proyek final (COMPLETED/CANCELLED) yang hanya
  /// boleh diubah statusnya.
  Future<void> updateProject(Project project, {bool statusOnly = false});
  Future<void> completeProject(String id);
  Future<void> deleteProject(String id);
}
