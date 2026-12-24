import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/access.dart';
import '../../../../core/responsive/breakpoints.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../widgets/financial_chart_card.dart';
import '../widgets/kpi_cards_section.dart';
import '../widgets/project_calendar_card.dart';
import '../widgets/project_counts_card.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(authProvider).user?.role;
    final canSeeFinancials = Access.canViewDashboardSummary(role);

    return SingleChildScrollView(
      padding: EdgeInsets.all(context.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Dashboard', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          const ProjectCountsCard(),
          if (canSeeFinancials) ...[
            const SizedBox(height: 16),
            const KpiCardsSection(),
            const SizedBox(height: 24),
            const FinancialChartCard(),
          ],
          const SizedBox(height: 24),
          const ProjectCalendarCard(),
        ],
      ),
    );
  }
}
