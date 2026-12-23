import '../entities/dashboard_summary.dart';

abstract interface class DashboardRepository {
  /// Mengambil ringkasan finansial dari `GET /dashboard/summary` beserta
  /// daftar nilai kontrak proyek untuk grafik.
  Future<DashboardSummary> fetchSummary();
  Future<ProjectCounts> fetchProjectCounts();
  Future<List<DashboardCalendarEvent>> fetchCalendarEvents();
}
