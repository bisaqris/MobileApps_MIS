import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mis_app/features/auth/data/repositories/auth_repository.dart';
import 'package:mis_app/features/auth/domain/entities/user.dart';
import 'package:mis_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:mis_app/features/auth/presentation/providers/auth_state.dart';
import 'package:mis_app/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:mis_app/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:mis_app/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:mis_app/features/dashboard/presentation/widgets/project_counts_card.dart';
import 'package:table_calendar/table_calendar.dart';

class _FakeAuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAuthNotifier extends AuthNotifier {
  _FakeAuthNotifier() : super(repository: _FakeAuthRepo()) {
    state = const AuthState(
      status: AuthStatus.authenticated,
      user: User(id: 'u1', name: 'Director', email: 'd@x.com', role: UserRole.director),
    );
  }
}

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
          fullName: 'Project A',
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

    const mockCounts = ProjectCounts(
      total: 6,
      byCategory: {'EVENT': 2, 'WEDDING': 4},
      byStatus: {'IN_PROGRESS': 2, 'COMPLETED': 3, 'CANCELLED': 1},
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((ref) => _FakeAuthNotifier()),
          dashboardSummaryProvider.overrideWith((ref) async => mockSummary),
          calendarEventsProvider.overrideWith((ref) async => mockEvents),
          projectCountsProvider.overrideWith((ref) async => mockCounts),
        ],
        child: const MaterialApp(
          home: Scaffold(body: DashboardPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total Nilai Kontrak'), findsOneWidget);
    expect(find.text('Total Dibayar'), findsOneWidget);
    expect(find.text('Sisa Tagihan'), findsOneWidget);
    expect(find.text('Total Biaya Proyek'), findsOneWidget);
    expect(find.byType(BarChart), findsOneWidget);
    expect(find.byType(TableCalendar<DashboardCalendarEvent>), findsOneWidget);
    expect(find.text('Annual Summit Livestream'), findsOneWidget);
  });

  testWidgets('ProjectCountsCard 5 item di mobile: item terakhir memanjang ke tepi kanan', (tester) async {
    // Lebar 500 -> padding card 20 -> inner 460 -> cols 3.
    // 5 item -> baris 1: 3 kolom penuh, baris 2: 2 kolom + 1 kolom terakhir
    // yang memanjang ke tepi kanan (tanpa celah/slot kosong).
    const mockCounts = ProjectCounts(
      total: 5,
      byCategory: {},
      byStatus: {
        'IN_PROGRESS': 2,
        'COMPLETED': 2,
        'CANCELLED': 1,
        'ON_HOLD': 1,
      },
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          projectCountsProvider.overrideWith((ref) async => mockCounts),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 500,
              height: 600,
              child: ProjectCountsCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // inner width = 500 - 2*20 (padding card) = 460
    const gap = 12.0;
    // cols = 3 (inner width >= 420).
    final card0 = tester.getRect(find.byKey(const Key('count-card-0')));
    final card1 = tester.getRect(find.byKey(const Key('count-card-1')));
    final card2 = tester.getRect(find.byKey(const Key('count-card-2')));
    final cardWidth = card0.width;

    // Baris 1: 3 kartu penuh (indeks 0..2), lebar kolom penuh yang sama.
    for (final r in [card0, card1, card2]) {
      expect(r.width, closeTo(cardWidth, 0.5), reason: 'kartu penuh lebar kolom');
    }

    // Baris 2: 2 item, yang terakhir (indeks 4) memanjang mengisi sisa slot.
    final last = tester.getRect(find.byKey(const Key('count-card-4')));
    // Lebar = 2 kolom + 1 gap.
    expect(last.width, closeTo(2 * cardWidth + gap, 0.5), reason: 'kartu terakhir memanjang');
    // Tepi kanan kartu terakhir rata persis dengan tepi kanan baris penuh di atas.
    expect(last.right, closeTo(card2.right, 0.5), reason: 'tepi kanan rata dengan baris penuh');
    // Kartu terakhir dimulai tepat setelah kartu pertama baris 2 + gap.
    expect(last.left, closeTo(card0.left + cardWidth + gap, 0.5));

    // Tidak ada overflow (tidak ada exception) dan tidak ada kartu terpotong.
    expect(tester.takeException(), isNull);
  });
}
