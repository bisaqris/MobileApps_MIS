abstract final class ApiEndpoints {
  static const login = '/auth/login';
  static const me = '/auth/me';

  static const health = '/health';

  static const users = '/users';

  static const companyClients = '/company-clients';
  static const clients = '/clients';

  static const manpower = '/manpower';

  static const projects = '/projects';
  static String projectById(String id) => '/projects/$id';
  static String projectTasks(String projectId) => '/projects/$projectId/tasks';

  static const costCategories = '/production-cost-categories';
  static String costCategoryById(String id) =>
      '/production-cost-categories/$id';

  static const invoiceSettings = '/invoice-settings';

  static const quotations = '/quotations';
  static String quotationsByProject(String projectId) =>
      '/quotations/project/$projectId';
  static String quotationById(String id) => '/quotations/$id';

  static const invoices = '/invoices';
  static String invoicesByProject(String projectId) =>
      '/invoices/project/$projectId';
  static String invoiceStatus(String id) => '/invoices/$id/status';

  static const productionCosts = '/production-costs';
  static const productionCostApplications = '/production-costs/applications';
  static String productionCostsByProject(String projectId) =>
      '/production-costs/project/$projectId';
  static String productionCostById(String id) => '/production-costs/$id';
  static String productionCostSubmit(String id) =>
      '/production-costs/$id/submit';
  static String productionCostApprove(String id) =>
      '/production-costs/$id/approve';
  static String productionCostReject(String id) =>
      '/production-costs/$id/reject';

  static const calendarEvents = '/calendar/events';
}
