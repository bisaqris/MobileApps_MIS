import '../../features/auth/domain/entities/user.dart';

/// Aturan akses UI yang diselaraskan dengan dekorator `@Roles(...)` di backend.
/// Role `null` (belum termuat) dianggap tidak punya akses tulis.
abstract final class Access {
  static bool _is(UserRole? role, Set<UserRole> allowed) =>
      role != null && allowed.contains(role);

  static const financial = {
    UserRole.director,
    UserRole.finance,
    UserRole.sales,
  };

  // Dashboard
  static bool canViewDashboardSummary(UserRole? r) => _is(r, financial);

  // Project
  static bool canCreateProject(UserRole? r) => _is(r, financial);
  static bool canUpdateProject(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});
  static bool canDeleteProject(UserRole? r) =>
      _is(r, {UserRole.director, UserRole.finance});
  static bool canCompleteProject(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});
  static bool canWriteTask(UserRole? r) =>
      _is(r, {UserRole.director, UserRole.finance, UserRole.projectManager});
  static bool canUpdateTaskProgress(UserRole? r) => _is(
      r, {UserRole.director, UserRole.projectManager, UserRole.production});
  static bool canWriteProjectMember(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});
  static bool canWriteProjectLink(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});
  static bool canWriteProjectProgress(UserRole? r) => _is(
      r, {UserRole.director, UserRole.projectManager, UserRole.production});
  static bool canDeleteProjectProgress(UserRole? r) =>
      _is(r, {UserRole.director, UserRole.projectManager});
  static bool canWriteAttachment(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});

  // Production cost
  static bool canReadProductionCost(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});
  static bool canWriteProductionCost(UserRole? r) =>
      _is(r, {UserRole.director, UserRole.finance, UserRole.projectManager});
  static bool canSubmitProductionCost(UserRole? r) =>
      _is(r, {UserRole.projectManager});
  static bool canApproveProductionCost(UserRole? r) =>
      _is(r, {UserRole.director});

  // Quotation / Invoice / Payment
  static bool canReadQuotation(UserRole? r) => _is(r, financial);
  static bool canWriteQuotation(UserRole? r) => _is(r, financial);
  static bool canDecideQuotation(UserRole? r) => _is(r, {UserRole.director});
  static bool canReadInvoice(UserRole? r) => _is(r, financial);
  static bool canWriteInvoice(UserRole? r) =>
      _is(r, {UserRole.director, UserRole.finance});
  static bool canReadPayment(UserRole? r) => _is(r, financial);
  static bool canWritePayment(UserRole? r) => _is(r, financial);

  // Client / Company
  static bool canWriteClient(UserRole? r) => _is(r, financial);
  static bool canDeleteClient(UserRole? r) =>
      _is(r, {UserRole.director, UserRole.finance});
  static bool canWriteCompany(UserRole? r) => _is(r, financial);
  static bool canDeleteCompany(UserRole? r) =>
      _is(r, {UserRole.director, UserRole.finance});

  // Manpower / Position / Skill
  static bool canWritePosition(UserRole? r) => _is(r, {UserRole.director});
  static bool canWriteSkill(UserRole? r) => _is(r, financial);
  static bool canWriteManpower(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});
  static bool canDeleteManpower(UserRole? r) => _is(r, financial);

  // Settings
  static bool canWriteCategoryCost(UserRole? r) => _is(r, {UserRole.director});
  static bool canReadInvoiceSetting(UserRole? r) => _is(r, financial);
  static bool canWriteInvoiceSetting(UserRole? r) =>
      _is(r, {UserRole.director});
  static bool canReadCompanySetting(UserRole? r) => _is(r, financial);
  static bool canWriteCompanySetting(UserRole? r) =>
      _is(r, {UserRole.director});

  // Users
  static bool canReadUsers(UserRole? r) => _is(r, {UserRole.director});
  static bool canWriteUser(UserRole? r) => _is(r, financial);
  static bool canReadProjectManagers(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});
  static bool canReadProductionTeam(UserRole? r) =>
      _is(r, {...financial, UserRole.projectManager});
}
