abstract final class ApiEndpoints {
  static const login = '/auth/login';
  static const refresh = '/auth/refresh';
  static const logout = '/auth/logout';
  static const me = '/auth/me';
  static const meAvatar = '/auth/me/avatar';
  static const mePassword = '/auth/me/password';

  static const health = '/health';

  static const dashboardSummary = '/dashboard/summary';
  static const dashboardProjectCounts = '/dashboard/project-counts';

  static const users = '/users';
  static const projectManagers = '/users/project-managers';
  static const productionTeam = '/users/production-team';

  static const companyClients = '/company-clients';
  static const companySettings = '/company-settings';
  static const clients = '/clients';
  static const clientsImport = '/clients/import';

  static const positions = '/positions';
  static const manpower = '/manpower';
  static const manpowerSkills = '/manpower/skills';

  static const projects = '/projects';
  static String projectById(String id) => '/projects/$id';
  static String projectComplete(String id) => '/projects/$id/complete';
  static String projectTasks(String projectId) => '/projects/$projectId/tasks';
  static String projectMembers(String projectId) =>
      '/projects/$projectId/members';
  static String projectMember(String projectId, String userId) =>
      '/projects/$projectId/members/$userId';
  static String projectLinks(String projectId) => '/projects/$projectId/links';
  static String projectLink(String projectId, String linkId) =>
      '/projects/$projectId/links/$linkId';
  static String projectProgress(String projectId) =>
      '/projects/$projectId/progress';
  static String projectProgressById(String projectId, String progressId) =>
      '/projects/$projectId/progress/$progressId';
  static String projectAttachments(String projectId) =>
      '/projects/$projectId/attachments';
  static String projectAttachment(String projectId, String id) =>
      '/projects/$projectId/attachments/$id';
  static String projectAttachmentDownload(String projectId, String id) =>
      '/projects/$projectId/attachments/$id/download';
  static String projectPayments(String projectId) =>
      '/projects/$projectId/payments';

  static const tasks = '/tasks';
  static String taskById(String id) => '/tasks/$id';
  static String taskProgress(String id) => '/tasks/$id/progress';

  static const costCategories = '/production-cost-categories';
  static String costCategoryById(String id) =>
      '/production-cost-categories/$id';

  static const invoiceSettings = '/invoice-settings';

  static const quotations = '/quotations';
  static String quotationsByProject(String projectId) =>
      '/quotations/project/$projectId';
  static String quotationById(String id) => '/quotations/$id';
  static String quotationStatus(String id) => '/quotations/$id/status';
  static String quotationPreview(String id) => '/quotations/$id/preview';

  static const invoices = '/invoices';
  static String invoicesByProject(String projectId) =>
      '/invoices/project/$projectId';
  static String invoiceById(String id) => '/invoices/$id';
  static String invoiceStatus(String id) => '/invoices/$id/status';
  static String invoicePreview(String id) => '/invoices/$id/preview';

  static const productionCosts = '/production-costs';
  static const productionCostApplications = '/production-costs/applications';
  static String productionCostsByProject(String projectId) =>
      '/production-costs/project/$projectId';
  static String productionCostById(String id) => '/production-costs/$id';
  static String productionCostReview(String id) =>
      '/production-costs/$id/review';
  static String productionCostSubmit(String id) =>
      '/production-costs/$id/submit';
  static String productionCostApprove(String id) =>
      '/production-costs/$id/approve';
  static String productionCostReject(String id) =>
      '/production-costs/$id/reject';

  static const calendarEvents = '/calendar/events';
}
