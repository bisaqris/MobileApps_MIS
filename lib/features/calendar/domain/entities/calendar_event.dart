import 'package:equatable/equatable.dart';

/// Event kalender turunan (backend: CalendarController /calendar/events).
///
/// Tipe:
/// - `EVENT`       : proyek (rentang `date`..`endDate`)
/// - `TASK`        : deadline task (`date` saja)
/// - `INVOICE_DUE` : jatuh tempo invoice (`date` saja, hanya role finansial)
class CalendarEvent extends Equatable {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    this.endDate,
    required this.type,
    this.projectId = '',
  });

  final String id;
  final String title;
  final DateTime date;
  final DateTime? endDate;
  final String type; // EVENT | TASK | INVOICE_DUE
  final String projectId;

  /// Rentang akhir efektif: `endDate` atau `date` bila titik.
  DateTime get effectiveEnd => endDate ?? date;

  /// Apakah event terjadi pada [day] (inklusif rentang).
  bool occursOn(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    final start = DateTime(date.year, date.month, date.day);
    final end = DateTime(effectiveEnd.year, effectiveEnd.month, effectiveEnd.day);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    final start = _parse(json['date'] ?? json['startDate'] ?? json['eventDate']);
    final end = _parse(json['endDate']);
    return CalendarEvent(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? 'Event').toString(),
      date: start,
      endDate: end,
      type: (json['type'] ?? 'EVENT').toString().toUpperCase(),
      projectId: (json['projectId'] ?? '').toString(),
    );
  }

  static DateTime _parse(dynamic raw) {
    final parsed = DateTime.tryParse((raw ?? '').toString())?.toLocal();
    if (parsed == null) return DateTime.now();
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  @override
  List<Object?> get props => [id, title, date, endDate, type, projectId];
}
