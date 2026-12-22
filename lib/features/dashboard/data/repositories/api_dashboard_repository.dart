import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/repositories/dashboard_repository.dart';

const _useMockDashboard = bool.fromEnvironment('USE_MOCK', defaultValue: false);

class ApiDashboardRepository implements DashboardRepository {
  ApiDashboardRepository({required this.dio});

  final Dio dio;

  @override
  Future<DashboardSummary> fetchSummary() async {
    if (_useMockDashboard) {
      await Future.delayed(const Duration(milliseconds: 400));
      return _mockSummary;
    }

    try {
      final summaryRes = await dio.get<Map<String, dynamic>>(
        ApiEndpoints.dashboardSummary,
      );
      final raw = unwrapApiData(summaryRes.data);
      final summary = raw is Map<String, dynamic> ? raw : const <String, dynamic>{};

      final totalContract = _toInt(summary['totalContractValue']);
      final totalPaid = _toInt(summary['totalPaid']);
      final restOfBill = _toInt(summary['restOfBill']);
      final totalCost = _toInt(summary['approvedProductionCost']);

      // Grafik per proyek memakai daftar proyek (contract value tersedia;
      // nilai paid/cost per proyek tidak disediakan backend).
      List<DashboardChartPoint> points = const [];
      try {
        final projectsRes = await dio.get<dynamic>(
          ApiEndpoints.projects,
          queryParameters: {'limit': 100},
        );
        final projectItems = _extractList(unwrapApiData(projectsRes.data));
        final rows = projectItems
            .map((item) => (
                  name: (item['name'] ?? 'Project').toString(),
                  contract: _toInt(item['contractValue']),
                ))
            .toList()
          ..sort((a, b) => b.contract.compareTo(a.contract));
        points = [
          for (final row in rows)
            DashboardChartPoint(
              label: _shortLabel(row.name),
              fullName: row.name,
              contractValue: row.contract,
            ),
        ];
      } catch (_) {
        // Grafik opsional: KPI tetap tampil walau daftar proyek gagal dimuat.
      }

      return DashboardSummary(
        totalContract: totalContract,
        totalPaid: totalPaid,
        restOfBill: restOfBill,
        totalProjectCost: totalCost,
        financialSeries: points,
      );
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memuat ringkasan dashboard.',
      ));
    }
  }

  @override
  Future<ProjectCounts> fetchProjectCounts() async {
    if (_useMockDashboard) {
      await Future.delayed(const Duration(milliseconds: 300));
      return const ProjectCounts(
        total: 4,
        byStatus: {'DRAFT': 1, 'ACTIVE': 1, 'COMPLETED': 2},
        byCategory: {'EVENT': 1, 'WEDDING': 1, 'FILM_PRODUCTION': 1},
      );
    }
    try {
      final res = await dio.get<dynamic>(ApiEndpoints.dashboardProjectCounts);
      final raw = unwrapApiData(res.data);
      if (raw is Map<String, dynamic>) return ProjectCounts.fromJson(raw);
      return const ProjectCounts(total: 0, byCategory: {}, byStatus: {});
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memuat jumlah proyek.',
      ));
    }
  }

  @override
  Future<List<DashboardCalendarEvent>> fetchCalendarEvents() async {
    if (_useMockDashboard) {
      await Future.delayed(const Duration(milliseconds: 400));
      return _mockEvents;
    }

    try {
      final response = await dio.get<Map<String, dynamic>>(
        ApiEndpoints.calendarEvents,
      );
      final raw = unwrapApiData(response.data);
      final items = _extractList(raw);
      return items.map(DashboardCalendarEvent.fromJson).toList();
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(
        e,
        fallback: 'Gagal memuat jadwal event proyek.',
      ));
    }
  }

  List<Map<String, dynamic>> _extractList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList();
    }
    if (raw is Map<String, dynamic>) {
      final nested = raw['items'] ?? raw['projects'] ?? raw['events'];
      if (nested is List) {
        return nested.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }

  int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.round();
    return num.tryParse(value.toString())?.round() ?? 0;
  }

  /// Label pendek 2 baris untuk sumbu X (nama lengkap tetap di tooltip).
  String _shortLabel(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.length == 1) return words.first;
    final half = (words.length / 2).ceil();
    final first = words.take(half).join(' ');
    final second = words.skip(half).join(' ');
    return '$first\n$second';
  }

  static final _mockSummary = const DashboardSummary(
    totalContract: 180000000,
    totalPaid: 95000000,
    restOfBill: 85000000,
    totalProjectCost: 62000000,
    financialSeries: [
      DashboardChartPoint(
        label: 'The Onsen',
        fullName: 'The Onsen',
        contractValue: 18000000,
      ),
      DashboardChartPoint(
        label: 'Berkah Abadi',
        fullName: 'CV Berkah Abadi Corporate Video',
        contractValue: 45000000,
      ),
      DashboardChartPoint(
        label: 'Nusantara',
        fullName: 'Nusantara Fest',
        contractValue: 95000000,
      ),
      DashboardChartPoint(
        label: 'Annual Summit\nLivestream',
        fullName: 'Annual Summit Livestream',
        contractValue: 22000000,
      ),
    ],
  );

  static final _now = DateTime.now();
  static final _mockEvents = [
    DashboardCalendarEvent(
      id: '1',
      title: 'Annual Summit Livestream',
      type: 'EVENT',
      date: DateTime(_now.year, _now.month, _now.day),
    ),
    DashboardCalendarEvent(
      id: '2',
      title: 'CV Berkah Abadi Corporate Video',
      type: 'EVENT',
      date: DateTime(_now.year, _now.month, _now.day).add(const Duration(days: 3)),
    ),
  ];
}
