import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/responsive/breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../domain/entities/calendar_event.dart';
import '../providers/calendar_providers.dart';

/// Halaman Calendar: menampilkan event proyek, deadline task, dan jatuh tempo
/// invoice sesuai role pengguna (backend: `GET /calendar/events`).
class CalendarPage extends ConsumerStatefulWidget {
  const CalendarPage({super.key});

  @override
  ConsumerState<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends ConsumerState<CalendarPage> {
  DateTime _focusedDay = DateTime.now();
  DateTime _selectedDay = DateTime.now();

  static const _typeLabels = {
    'EVENT': 'Event Proyek',
    'TASK': 'Deadline Task',
    'INVOICE_DUE': 'Jatuh Tempo Invoice',
  };

  static BadgeTone _tone(String type) => switch (type) {
        'EVENT' => BadgeTone.info,
        'TASK' => BadgeTone.progress,
        'INVOICE_DUE' => BadgeTone.warning,
        _ => BadgeTone.neutral,
      };

  List<CalendarEvent> _eventsForDay(
    DateTime day,
    List<CalendarEvent> events,
  ) =>
      events.where((e) => e.occursOn(day)).toList();

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(calendarEventsProvider);
    final filter = ref.watch(calendarTypeFilterProvider);
    final pad = context.pagePadding;

    return RefreshIndicator(
      onRefresh: () async => ref.refresh(calendarEventsProvider.future),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Calendar',
                    style: Theme.of(context).textTheme.headlineMedium),
                IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: () => ref.invalidate(calendarEventsProvider),
                  icon: const Icon(Iconsax.refresh, size: 18),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: filter == null,
                  onSelected: (_) =>
                      ref.read(calendarTypeFilterProvider.notifier).state = null,
                ),
                for (final type in _typeLabels.keys)
                  ChoiceChip(
                    label: Text(_typeLabels[type]!),
                    selected: filter == type,
                    onSelected: (_) => ref
                        .read(calendarTypeFilterProvider.notifier)
                        .state = type,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            eventsAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    e.toString().replaceFirst('Exception: ', ''),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              ),
              data: (events) {
                final selectedEvents =
                    _eventsForDay(_selectedDay, events);
                return LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 720;
                    final calendarWidget = TableCalendar<CalendarEvent>(
                      firstDay: DateTime.utc(2020, 1, 1),
                      lastDay: DateTime.utc(2035, 12, 31),
                      focusedDay: _focusedDay,
                      selectedDayPredicate: (day) =>
                          isSameDay(_selectedDay, day),
                      eventLoader: (day) => _eventsForDay(day, events),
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
                        ref.read(calendarFocusMonthProvider.notifier).state =
                            focusedDay;
                      },
                    );

                    final eventList = _SelectedDayEvents(
                      selectedDay: _selectedDay,
                      events: selectedEvents,
                      typeLabels: _typeLabels,
                      toneFor: _tone,
                    );

                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: calendarWidget),
                          const SizedBox(width: 24),
                          Expanded(flex: 2, child: eventList),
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
                        eventList,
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
    required this.typeLabels,
    required this.toneFor,
  });

  final DateTime selectedDay;
  final List<CalendarEvent> events;
  final Map<String, String> typeLabels;
  final BadgeTone Function(String) toneFor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Jadwal · ${Formatters.date(selectedDay)}',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        if (events.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('Tidak ada event pada tanggal ini.'),
          )
        else
          for (final e in events)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                onTap: e.projectId.isEmpty
                    ? null
                    : () => context.push('/projects/${e.projectId}'),
                leading: Icon(
                  switch (e.type) {
                    'TASK' => Iconsax.task_square,
                    'INVOICE_DUE' => Iconsax.receipt_item,
                    _ => Iconsax.calendar_1,
                  },
                  color: AppColors.primary,
                ),
                title: Text(e.title,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  e.endDate != null && e.endDate != e.date
                      ? '${Formatters.date(e.date)} – ${Formatters.date(e.endDate!)}'
                      : Formatters.date(e.date),
                ),
                trailing: StatusBadge(
                  label: typeLabels[e.type] ?? e.type,
                  tone: toneFor(e.type),
                ),
              ),
            ),
      ],
    );
  }
}
