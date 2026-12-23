import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/repositories/api_dashboard_repository.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../../domain/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  return ApiDashboardRepository(dio: ref.watch(dioProvider));
});

final dashboardSummaryProvider =
    FutureProvider.autoDispose<DashboardSummary>((ref) {
  return ref.watch(dashboardRepositoryProvider).fetchSummary();
});

final projectCountsProvider = FutureProvider.autoDispose<ProjectCounts>((ref) {
  return ref.watch(dashboardRepositoryProvider).fetchProjectCounts();
});

final calendarEventsProvider =
    FutureProvider.autoDispose<List<DashboardCalendarEvent>>((ref) {
  return ref.watch(dashboardRepositoryProvider).fetchCalendarEvents();
});
