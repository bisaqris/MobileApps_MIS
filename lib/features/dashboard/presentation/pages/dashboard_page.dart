import 'package:flutter/material.dart';

import '../../../../core/responsive/breakpoints.dart';
import '../widgets/financial_chart_card.dart';
import '../widgets/kpi_cards_section.dart';
import '../widgets/project_calendar_card.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(context.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Dashboard', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          const KpiCardsSection(),
          const SizedBox(height: 24),
          const FinancialChartCard(),
          const SizedBox(height: 24),
          const ProjectCalendarCard(),
        ],
      ),
    );
  }
}
