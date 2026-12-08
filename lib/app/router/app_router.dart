import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mis_app/features/approvals/presentation/pages/approval_list_page.dart';
import 'package:mis_app/features/clients/presentation/pages/client_list_page.dart';
import 'package:mis_app/features/companies/presentation/pages/company_list_page.dart';
import 'package:mis_app/features/manpower/presentation/pages/manpower_list_page.dart';
import 'package:mis_app/features/positions/presentation/pages/position_list_page.dart';
import 'package:mis_app/features/projects/presentation/pages/project_detail_page.dart';
import 'package:mis_app/features/projects/presentation/pages/project_history_page.dart';
import 'package:mis_app/features/settings/presentation/pages/category_cost_page.dart';
import 'package:mis_app/features/settings/presentation/pages/invoice_setting_page.dart';
import 'package:mis_app/features/skills/presentation/pages/skill_list_page.dart';

import '../../core/widgets/app_shell.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/providers/auth_notifier.dart';
import '../../features/auth/presentation/providers/auth_state.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/projects/presentation/pages/project_list_page.dart';

abstract final class AppRoutes {
  static const login = '/login';
  static const dashboard = '/dashboard';
  static const approvals = '/approvals';
  static const projects = '/projects';
  static const history = '/history';
  static const manpower = '/manpower';
  static const skills = '/skills';
  static const positions = '/positions';
  static const clients = '/clients';
  static const companies = '/companies';
  static const categoryCost = '/settings/category-cost';
  static const invoiceSetting = '/settings/invoice';
  static const profile = '/profile';
}

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.dashboard,
    refreshListenable: _AuthRefreshListenable(ref),
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isLoggedIn = authState.status == AuthStatus.authenticated;
      final isLoggingIn = state.uri.path == AppRoutes.login;

      if (!isLoggedIn && !isLoggingIn) return AppRoutes.login;
      if (isLoggedIn && isLoggingIn) return AppRoutes.dashboard;

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginPage(),
      ),
      ShellRoute(
        builder: (_, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.dashboard,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: DashboardPage()),
          ),
          GoRoute(
            path: AppRoutes.projects,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: ProjectListPage()),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) {
                  final id = state.pathParameters['id'] ?? '';
                  return ProjectDetailPage(projectId: id);
                },
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.approvals,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: ApprovalListPage()),
          ),
          GoRoute(
            path: AppRoutes.history,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: ProjectHistoryPage()),
          ),
          GoRoute(
            path: AppRoutes.skills,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: SkillListPage()),
          ),
          GoRoute(
            path: AppRoutes.manpower,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: ManpowerListPage()),
          ),
          GoRoute(
            path: AppRoutes.positions,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: PositionListPage()),
          ),
          GoRoute(
            path: AppRoutes.companies,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: CompanyListPage()),
          ),
          GoRoute(
            path: AppRoutes.categoryCost,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: CategoryCostPage()),
          ),
          GoRoute(
            path: AppRoutes.invoiceSetting,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: InvoiceSettingPage()),
          ),
          GoRoute(
            path: AppRoutes.clients,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: ClientListPage()),
          ),
          GoRoute(
            path: AppRoutes.profile,
            pageBuilder: (_, __) =>
                const NoTransitionPage(child: ProfilePage()),
          ),
        ],
      ),
    ],
  );
});

class _AuthRefreshListenable extends ChangeNotifier {
  _AuthRefreshListenable(this._ref) {
    _ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
}
