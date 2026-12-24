import 'package:equatable/equatable.dart';

enum ApprovalStatus { pending, approved, rejected }

extension ApprovalStatusX on ApprovalStatus {
  String get label {
    switch (this) {
      case ApprovalStatus.pending:
        return 'Menunggu';
      case ApprovalStatus.approved:
        return 'Disetujui';
      case ApprovalStatus.rejected:
        return 'Ditolak';
    }
  }

  String get apiValue {
    switch (this) {
      case ApprovalStatus.pending:
        return 'PENDING';
      case ApprovalStatus.approved:
        return 'APPROVED';
      case ApprovalStatus.rejected:
        return 'REJECTED';
    }
  }
}

class ApprovalItem extends Equatable {
  const ApprovalItem({
    required this.id,
    required this.projectId,
    required this.projectName,
    required this.category,
    required this.description,
    required this.executorName,
    required this.unitPrice,
    required this.quantity,
    this.frequency = 1,
    this.period,
    required this.amount,
    required this.status,
    this.rejectionNote,
    this.statusNote,
    this.submittedAt,
    this.approvedAt,
    this.approvedByName,
    this.createdByName,
    required this.createdAt,
  });

  final String id;
  final String projectId;
  final String projectName;
  final String category;
  final String description;
  final String executorName;
  final int unitPrice;
  final int quantity;
  final int frequency;
  final String? period;
  final int amount;
  final ApprovalStatus status;
  final String? rejectionNote;
  final String? statusNote;
  final DateTime? submittedAt;
  final DateTime? approvedAt;
  final String? approvedByName;
  final String? createdByName;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
        id,
        projectId,
        projectName,
        category,
        description,
        executorName,
        unitPrice,
        quantity,
        frequency,
        period,
        amount,
        status,
        rejectionNote,
        statusNote,
        submittedAt,
        approvedAt,
        approvedByName,
        createdByName,
        createdAt,
      ];
}
