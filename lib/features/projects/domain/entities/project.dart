import 'package:equatable/equatable.dart';

enum ProjectStatus { draft, active, onHold, completed, cancelled }

extension ProjectStatusX on ProjectStatus {
  String get label {
    switch (this) {
      case ProjectStatus.draft:
        return 'NEW';
      case ProjectStatus.active:
        return 'ON PROGRESS';
      case ProjectStatus.onHold:
        return 'ON HOLD';
      case ProjectStatus.completed:
        return 'DONE';
      case ProjectStatus.cancelled:
        return 'CANCELLED';
    }
  }

  String get apiValue {
    switch (this) {
      case ProjectStatus.draft:
        return 'DRAFT';
      case ProjectStatus.active:
        return 'ACTIVE';
      case ProjectStatus.onHold:
        return 'ON_HOLD';
      case ProjectStatus.completed:
        return 'COMPLETED';
      case ProjectStatus.cancelled:
        return 'CANCELLED';
    }
  }

  /// Proyek final (COMPLETED/CANCELLED) terkunci; hanya status yang boleh diubah.
  bool get isLocked =>
      this == ProjectStatus.completed || this == ProjectStatus.cancelled;
}

enum ProjectCategory { event, corporateVideo, filmProduction, wedding, other }

extension ProjectCategoryX on ProjectCategory {
  String get label {
    switch (this) {
      case ProjectCategory.event:
        return 'Event';
      case ProjectCategory.corporateVideo:
        return 'Corporate Video';
      case ProjectCategory.filmProduction:
        return 'Film Production';
      case ProjectCategory.wedding:
        return 'Wedding';
      case ProjectCategory.other:
        return 'Content Video/Marketing';
    }
  }

  String get apiValue {
    switch (this) {
      case ProjectCategory.event:
        return 'EVENT';
      case ProjectCategory.corporateVideo:
        return 'CORPORATE_VIDEO';
      case ProjectCategory.filmProduction:
        return 'FILM_PRODUCTION';
      case ProjectCategory.wedding:
        return 'WEDDING';
      case ProjectCategory.other:
        return 'OTHER';
    }
  }
}

class Project extends Equatable {
  const Project({
    required this.id,
    required this.name,
    required this.category,
    required this.clientId,
    this.clientName = '-',
    required this.manager,
    this.projectManagerId,
    required this.contractValue,
    this.eventDate,
    this.startDate,
    this.endDate,
    this.venue,
    this.description,
    this.clientType,
    this.partnershipModel,
    this.brief,
    required this.status,
  });

  final String id;
  final String name;
  final ProjectCategory category;
  final String clientId;
  final String clientName;
  final String manager;
  final String? projectManagerId;
  final int contractValue;
  final DateTime? eventDate;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? venue;
  final String? description;
  final String? clientType;
  final String? partnershipModel;

  /// General brief (HTML); hanya diubah lewat detail proyek.
  final String? brief;
  final ProjectStatus status;

  bool get isLocked => status.isLocked;

  /// Tanggal representatif untuk daftar/filter ketika eventDate kosong.
  DateTime get referenceDate =>
      eventDate ?? startDate ?? endDate ?? DateTime.fromMillisecondsSinceEpoch(0);

  Project copyWith({
    String? id,
    String? name,
    ProjectCategory? category,
    String? clientId,
    String? clientName,
    String? manager,
    String? projectManagerId,
    int? contractValue,
    DateTime? eventDate,
    bool clearEventDate = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? endDate,
    bool clearEndDate = false,
    String? venue,
    String? description,
    String? clientType,
    String? partnershipModel,
    String? brief,
    ProjectStatus? status,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      clientId: clientId ?? this.clientId,
      clientName: clientName ?? this.clientName,
      manager: manager ?? this.manager,
      projectManagerId: projectManagerId ?? this.projectManagerId,
      contractValue: contractValue ?? this.contractValue,
      eventDate: clearEventDate ? null : (eventDate ?? this.eventDate),
      startDate: clearStartDate ? null : (startDate ?? this.startDate),
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      venue: venue ?? this.venue,
      description: description ?? this.description,
      clientType: clientType ?? this.clientType,
      partnershipModel: partnershipModel ?? this.partnershipModel,
      brief: brief ?? this.brief,
      status: status ?? this.status,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        category,
        clientId,
        clientName,
        manager,
        projectManagerId,
        contractValue,
        eventDate,
        startDate,
        endDate,
        venue,
        description,
        clientType,
        partnershipModel,
        brief,
        status,
      ];
}
