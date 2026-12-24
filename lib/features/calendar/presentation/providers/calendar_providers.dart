import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/repositories/http_calendar_repository.dart';
import '../../domain/entities/calendar_event.dart';
import '../../domain/repositories/calendar_repository.dart';

final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  return HttpCalendarRepository(dio: ref.watch(dioProvider));
});

/// Bulan yang sedang difokuskan pada tampilan kalender.
final calendarFocusMonthProvider =
    StateProvider<DateTime>((ref) => DateTime.now());

/// Filter tipe event: null = semua, atau 'EVENT' / 'TASK' / 'INVOICE_DUE'.
final calendarTypeFilterProvider = StateProvider<String?>((ref) => null);

/// Event kalender pada rentang bulan fokus (dengan buffer ±7 hari agar
/// rentang proyek yang melintasi batas bulan tetap tampil).
final calendarEventsProvider =
    FutureProvider.autoDispose<List<CalendarEvent>>((ref) async {
  final month = ref.watch(calendarFocusMonthProvider);
  final first = DateTime(month.year, month.month, 1);
  final last = DateTime(month.year, month.month + 1, 0);
  final start = first.subtract(const Duration(days: 7));
  final end = last.add(const Duration(days: 7));

  final repo = ref.watch(calendarRepositoryProvider);
  final events = await repo.listEvents(start: start, end: end);
  final filter = ref.watch(calendarTypeFilterProvider);
  if (filter == null) return events;
  return events.where((e) => e.type == filter).toList();
});
