import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/shimmer_box.dart';
import '../../domain/entities/dashboard_summary.dart';
import '../providers/dashboard_providers.dart';

class ProjectCalendarCard extends ConsumerStatefulWidget {
  const ProjectCalendarCard({super.key});

  @override
  ConsumerState<ProjectCalendarCard> createState() =>
      _ProjectCalendarCardState();
}

class _ProjectCalendarCardState extends ConsumerState<ProjectCalendarCard> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<DashboardCalendarEvent> _eventsForDay(
    DateTime day,
    Map<DateTime, List<DashboardCalendarEvent>> grouped,
  ) {
    return grouped[_dateOnly(day)] ?? const [];
  }

  Map<DateTime, List<DashboardCalendarEvent>> _groupEvents(
    List<DashboardCalendarEvent> events,
  ) {
    final map = <DateTime, List<DashboardCalendarEvent>>{};
    for (final e in events) {
      final key = _dateOnly(e.date);
      map.putIfAbsent(key, () => []).add(e);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(calendarEventsProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Calendar Project',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: () => ref.invalidate(calendarEventsProvider),
                  icon: const Icon(Iconsax.refresh, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 12),
            eventsAsync.when(
              loading: () => const Column(
                children: [
                  ShimmerBox(height: 280, borderRadius: 12),
                  SizedBox(height: 16),
                  ShimmerBox(height: 64, borderRadius: 8),
                ],
              ),
              error: (err, _) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        err.toString().replaceFirst('Exception: ', ''),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () =>
                            ref.invalidate(calendarEventsProvider),
                        child: const Text('Muat ulang'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (events) {
                final grouped = _groupEvents(events);
                final selectedEvents = _eventsForDay(_selectedDay, grouped);

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 720;
                    final calendarWidget = TableCalendar<DashboardCalendarEvent>(
                      firstDay: DateTime.utc(2020, 1, 1),
                      lastDay: DateTime.utc(2035, 12, 31),
                      focusedDay: _focusedDay,
                      selectedDayPredicate: (day) =>
                          isSameDay(_selectedDay, day),
                      eventLoader: (day) => _eventsForDay(day, grouped),
                      startingDayOfWeek: StartingDayOfWeek.monday,
                      headerStyle: const HeaderStyle(
                        formatButtonVisible: false,
                        titleCentered: true,
                      ),
                      calendarStyle: CalendarStyle(
                        todayDecoration: BoxDecoration(
                          color: AppColors.primary50,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary),
                        ),
                        todayTextStyle: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        selectedDecoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        markerDecoration: const BoxDecoration(
                          color: AppColors.orange,
                          shape: BoxShape.circle,
                        ),
                        markersMaxCount: 3,
                      ),
                      onDaySelected: (selectedDay, focusedDay) {
                        setState(() {
                          _selectedDay = selectedDay;
                          _focusedDay = focusedDay;
                        });
                      },
                      onPageChanged: (focusedDay) {
                        _focusedDay = focusedDay;
                      },
                    );

                    final eventListWidget = _SelectedDayEvents(
                      selectedDay: _selectedDay,
                      events: selectedEvents,
                    );

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: calendarWidget),
                          const SizedBox(width: 24),
                          Expanded(flex: 2, child: eventListWidget),
                        ],
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        calendarWidget,
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 16),
                        eventListWidget,
                      ],
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectedDayEvents extends StatelessWidget {
  const _SelectedDayEvents({
    required this.selectedDay,
    required this.events,
  });

  final DateTime selectedDay;
  final List<DashboardCalendarEvent> events;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Schedule · ${Formatters.date(selectedDay)}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        if (events.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.gray50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.stroke),
            ),
            child: Text(
              'Tidak ada jadwal event proyek pada tanggal ini.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          )
        else
          for (final event in events)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primary50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.primary200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: AppColors.heading,
                        ),
                  ),
                  if (event.category.isNotEmpty || event.status.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (event.category.isNotEmpty) event.category,
                        if (event.status.isNotEmpty) event.status,
                      ].join(' • '),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (event.contractValue != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      Formatters.rupiah(event.contractValue!),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
      ],
    );
  }
}
