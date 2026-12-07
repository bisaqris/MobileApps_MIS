import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mis_app/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:mis_app/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:mis_app/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:table_calendar/table_calendar.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
  });

  testWidgets('Dashboard renders KPI cards, BarChart, and TableCalendar',
      (tester) async {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);

    const mockSummary = DashboardSummary(
      totalContract: 19000000,
      totalPaid: 5000000,
      restOfBill: 14000000,
      totalProjectCost: 8000000,
      financialSeries: [
        DashboardChartPoint(
          label: 'Project A',
          contractValue: 19000000,
          paidValue: 5000000,
          costValue: 8000000,
        ),
      ],
    );

    final mockEvents = [
      DashboardCalendarEvent(
        id: '1',
        title: 'Annual Summit Livestream',
        category: 'Event',
        status: 'ON_PROGRESS',
        date: todayDate,
        contractValue: 19000000,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardSummaryProvider.overrideWith((ref) async => mockSummary),
          calendarEventsProvider.overrideWith((ref) async => mockEvents),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DashboardPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Contract Value'), findsOneWidget);
    expect(find.text('Total Paid'), findsOneWidget);
    expect(find.text('Rest of the Bill'), findsOneWidget);
    expect(find.text('Total Project Cost'), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.byType(TableCalendar<DashboardCalendarEvent>), findsOneWidget);
    expect(find.text('Annual Summit Livestream'), findsOneWidget);
  });
}
