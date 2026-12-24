import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/repositories/calendar_repository.dart';

/// Implementasi HTTP untuk event kalender (backend: CalendarController).
class HttpCalendarRepository implements CalendarRepository {
  HttpCalendarRepository({required this.dio});

  final Dio dio;

  @override
  Future<List<CalendarEvent>> listEvents({DateTime? start, DateTime? end}) async {
    try {
      final response = await dio.get<dynamic>(
        ApiEndpoints.calendarEvents,
        queryParameters: {
          if (start != null) 'start': start.toIso8601String(),
          if (end != null) 'end': end.toIso8601String(),
        },
      );
      final raw = unwrapApiData(response.data);
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(CalendarEvent.fromJson)
          .toList();
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat jadwal kalender.'),
      );
    }
  }
}
