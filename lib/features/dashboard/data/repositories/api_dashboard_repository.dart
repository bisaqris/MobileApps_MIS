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
      final response = await dio.get<Map<String, dynamic>>(
        ApiEndpoints.projects,
      );
      final raw = unwrapApiData(response.data);
      final items = _extractList(raw);

      int totalContract = 0;
      int totalPaid = 0;
      int totalCost = 0;
      final points = <DashboardChartPoint>[];

      for (final item in items) {
        final contract = _toInt(item['contractValue']);
        final paid = _toInt(
          item['paidAmount'] ?? item['totalPaid'] ?? item['paid'],
        );
        final cost = _toInt(
          item['totalCost'] ??
              item['projectCost'] ??
              item['productionCost'] ??
              item['cost'],
        );

        totalContract += contract;
        totalPaid += paid;
        totalCost += cost;

        if (points.length < 6) {
          final name = (item['name'] ?? 'Project').toString();
          points.add(DashboardChartPoint(
            label: name.length > 12 ? '${name.substring(0, 11)}…' : name,
            contractValue: contract,
            paidValue: paid,
            costValue: cost,
          ));
        }
      }

      final restOfBill = (totalContract - totalPaid).clamp(0, totalContract);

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

  static final _mockSummary = const DashboardSummary(
    totalContract: 180000000,
    totalPaid: 95000000,
    restOfBill: 85000000,
    totalProjectCost: 62000000,
    financialSeries: [
      DashboardChartPoint(
        label: 'Summit Live',
        contractValue: 22000000,
        paidValue: 15000000,
        costValue: 8000000,
      ),
      DashboardChartPoint(
        label: 'Berkah Abadi',
        contractValue: 45000000,
        paidValue: 25000000,
        costValue: 18000000,
      ),
      DashboardChartPoint(
        label: 'Nusantara',
        contractValue: 95000000,
        paidValue: 45000000,
        costValue: 30000000,
      ),
      DashboardChartPoint(
        label: 'The Onsen',
        contractValue: 18000000,
        paidValue: 10000000,
        costValue: 6000000,
      ),
    ],
  );

  static final _now = DateTime.now();
  static final _mockEvents = [
    DashboardCalendarEvent(
      id: '1',
      title: 'Annual Summit Livestream',
      category: 'Event',
      status: 'ON_PROGRESS',
      date: DateTime(_now.year, _now.month, _now.day),
      contractValue: 22000000,
    ),
    DashboardCalendarEvent(
      id: '2',
      title: 'CV Berkah Abadi Corporate Video',
      category: 'Corporate Video',
      status: 'NEW',
      date: DateTime(_now.year, _now.month, _now.day).add(const Duration(days: 3)),
      contractValue: 45000000,
    ),
  ];
}
