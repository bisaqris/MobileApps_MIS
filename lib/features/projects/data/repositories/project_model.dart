import 'package:mis_app/features/projects/domain/entities/project.dart';

class ProjectModel extends Project {
  const ProjectModel({
    required super.id,
    required super.name,
    required super.category,
    required super.clientId,
    super.clientName = '-',
    required super.manager,
    super.projectManagerId,
    required super.contractValue,
    super.eventDate,
    super.startDate,
    super.endDate,
    super.venue,
    super.description,
    super.clientType,
    super.partnershipModel,
    super.brief,
    required super.status,
  });

  factory ProjectModel.fromProject(Project p) {
    return ProjectModel(
      id: p.id,
      name: p.name,
      category: p.category,
      clientId: p.clientId,
      clientName: p.clientName,
      manager: p.manager,
      projectManagerId: p.projectManagerId,
      contractValue: p.contractValue,
      eventDate: p.eventDate,
      startDate: p.startDate,
      endDate: p.endDate,
      venue: p.venue,
      description: p.description,
      clientType: p.clientType,
      partnershipModel: p.partnershipModel,
      brief: p.brief,
      status: p.status,
    );
  }

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? '').toString().toUpperCase();
    ProjectStatus status;

    switch (rawStatus) {
      case 'ACTIVE':
      case 'IN_PROGRESS':
      case 'ONPROGRESS':
        status = ProjectStatus.active;
        break;
      case 'COMPLETED':
      case 'DONE':
        status = ProjectStatus.completed;
        break;
      case 'ON_HOLD':
      case 'ON HOLD':
        status = ProjectStatus.onHold;
        break;
      case 'CANCELLED':
        status = ProjectStatus.cancelled;
        break;
      case 'DRAFT':
      case 'NEWPROJECT':
      default:
        status = ProjectStatus.draft;
        break;
    }

    final rawCat = (json['category'] ?? '').toString().toUpperCase();
    ProjectCategory category;
    if (rawCat.contains('CORPORATE')) {
      category = ProjectCategory.corporateVideo;
    } else if (rawCat.contains('FILM')) {
      category = ProjectCategory.filmProduction;
    } else if (rawCat.contains('WEDDING') || rawCat.contains('WEDING')) {
      category = ProjectCategory.wedding;
    } else if (rawCat.contains('OTHER') ||
        rawCat.contains('CONTENT') ||
        rawCat.contains('MARKETING')) {
      category = ProjectCategory.other;
    } else {
      category = ProjectCategory.event;
    }

    final clientId = (json['clientId'] ?? json['client_id'] ?? '').toString();
    String clientName = '-';

    if (json['client'] is Map) {
      final clientMap = json['client'] as Map<String, dynamic>;
      if (clientMap['company'] is Map && clientMap['company']['name'] != null) {
        clientName = clientMap['company']['name'].toString();
      } else if (clientMap['name'] != null) {
        clientName = clientMap['name'].toString();
      }
    } else if (json['client_name'] != null || json['clientName'] != null) {
      clientName = (json['client_name'] ?? json['clientName']).toString();
    }

    String manager = '-';
    final pmIdRaw = json['projectManagerId'] ?? json['project_manager_id'];
    final pmId = pmIdRaw == null || pmIdRaw.toString().isEmpty
        ? null
        : pmIdRaw.toString();
    if (json['projectManager'] is Map &&
        json['projectManager']['name'] != null) {
      manager = json['projectManager']['name'].toString();
    } else if (json['manager'] != null || json['project_manager'] != null) {
      manager = (json['manager'] ?? json['project_manager']).toString();
    }

    final numVal = num.tryParse((json['contractValue'] ??
                json['contract_value'] ??
                json['value'] ??
                0)
            .toString()) ??
        0;

    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      final s = value.toString();
      if (s.isEmpty) return null;
      return DateTime.tryParse(s)?.toLocal();
    }

    final startDate = parseDate(json['startDate'] ?? json['start_date']);
    final endDate = parseDate(json['endDate'] ?? json['end_date']);
    final eventDate = parseDate(json['eventDate'] ?? json['event_date']);

    String? optString(dynamic value) {
      if (value == null) return null;
      final s = value.toString();
      return s.isEmpty ? null : s;
    }

    return ProjectModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? json['project_name'] ?? '',
      category: category,
      clientId: clientId,
      clientName: clientName,
      manager: manager,
      projectManagerId: pmId,
      contractValue: numVal.toInt(),
      eventDate: eventDate,
      startDate: startDate,
      endDate: endDate,
      venue: optString(json['venue']),
      description: optString(json['description'] ?? json['generalBrief']),
      clientType: optString(json['clientType']),
      partnershipModel: optString(json['partnershipModel']),
      brief: optString(json['brief']),
      status: status,
    );
  }

  static String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Map<String, dynamic> toCreateJson() {
    return {
      'name': name,
      'category': category.apiValue,
      'clientId': clientId,
      if (projectManagerId != null && projectManagerId!.isNotEmpty)
        'projectManagerId': projectManagerId,
      'contractValue': contractValue,
      if (eventDate != null) 'eventDate': _dateOnly(eventDate!),
      if (startDate != null) 'startDate': _dateOnly(startDate!),
      if (endDate != null) 'endDate': _dateOnly(endDate!),
      if (venue != null && venue!.isNotEmpty) 'venue': venue,
      if (description != null && description!.isNotEmpty)
        'description': description,
      if (clientType != null && clientType!.isNotEmpty)
        'clientType': clientType,
      if (partnershipModel != null && partnershipModel!.isNotEmpty)
        'partnershipModel': partnershipModel,
    };
  }

  /// Payload update lengkap. Untuk proyek terkunci (COMPLETED/CANCELLED)
  /// backend hanya menerima `status`.
  Map<String, dynamic> toUpdateJson({bool statusOnly = false}) {
    if (statusOnly) return {'status': status.apiValue};
    return {
      'name': name,
      'category': category.apiValue,
      if (clientId.isNotEmpty) 'clientId': clientId,
      if (projectManagerId != null && projectManagerId!.isNotEmpty)
        'projectManagerId': projectManagerId,
      'contractValue': contractValue,
      if (eventDate != null) 'eventDate': _dateOnly(eventDate!),
      if (startDate != null) 'startDate': _dateOnly(startDate!),
      if (endDate != null) 'endDate': _dateOnly(endDate!),
      if (venue != null && venue!.isNotEmpty) 'venue': venue,
      if (description != null && description!.isNotEmpty)
        'description': description,
      if (clientType != null && clientType!.isNotEmpty)
        'clientType': clientType,
      if (partnershipModel != null && partnershipModel!.isNotEmpty)
        'partnershipModel': partnershipModel,
      'status': status.apiValue,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category.apiValue,
      'clientId': clientId,
      'clientName': clientName,
      'manager': manager,
      'projectManagerId': projectManagerId,
      'contractValue': contractValue,
      'eventDate': eventDate?.toIso8601String(),
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'venue': venue,
      'description': description,
      'clientType': clientType,
      'partnershipModel': partnershipModel,
      'brief': brief,
      'status': status.apiValue,
    };
  }
}
