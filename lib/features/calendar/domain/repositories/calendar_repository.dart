import '../../domain/entities/calendar_event.dart';

/// Kontrak akses jadwal kalender (backend: CalendarController).
///
/// Endpoint: `GET /calendar/events?start=<ISO>&end=<ISO>`
/// `start`/`end` opsional untuk menyaring rentang tanggal yang tampil.
abstract class CalendarRepository {
  Future<List<CalendarEvent>> listEvents({DateTime? start, DateTime? end});
}
