import 'package:mis_app/features/approvals/domain/entities/approval_item.dart';

class ApprovalModel extends ApprovalItem {
  const ApprovalModel({
    required super.id,
    required super.projectId,
    required super.projectName,
    required super.category,
    required super.description,
    required super.executorName,
    required super.unitPrice,
    required super.quantity,
    super.frequency,
    super.period,
    required super.amount,
    required super.status,
    super.rejectionNote,
    super.statusNote,
    super.submittedAt,
    super.approvedAt,
    super.approvedByName,
    super.createdByName,
    required super.createdAt,
  });

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    final s = value.toString();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s)?.toLocal();
  }

  static String? _optString(dynamic value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  factory ApprovalModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] ?? '').toString().toUpperCase();
    ApprovalStatus status;
    switch (rawStatus) {
      case 'APPROVED':
        status = ApprovalStatus.approved;
        break;
      case 'REJECTED':
      case 'REVISE':
        status = ApprovalStatus.rejected;
        break;
      case 'PENDING':
      default:
        status = ApprovalStatus.pending;
        break;
    }

    String projectName = 'Unknown Project';
    if (json['project'] is Map && json['project']['name'] != null) {
      projectName = json['project']['name'].toString();
    } else if (json['projectName'] != null || json['project_name'] != null) {
      projectName = (json['projectName'] ?? json['project_name']).toString();
    }

    final unitPrice =
        num.tryParse((json['unitPrice'] ?? json['unit_price'] ?? 0).toString())
                ?.toInt() ??
            0;
    final quantity = int.tryParse((json['quantity'] ?? 1).toString()) ?? 1;
    final frequency = int.tryParse((json['frequency'] ?? 1).toString()) ?? 1;
    final amount = num.tryParse((json['amount'] ?? 0).toString())?.toInt() ??
        (unitPrice * quantity * frequency);

    final createdAt = _parseDate(json['createdAt'] ?? json['created_at']) ??
        DateTime.now();

    String? approvedByName;
    if (json['approvedBy'] is Map && json['approvedBy']['name'] != null) {
      approvedByName = json['approvedBy']['name'].toString();
    }
    String? createdByName;
    if (json['createdBy'] is Map && json['createdBy']['name'] != null) {
      createdByName = json['createdBy']['name'].toString();
    }

    return ApprovalModel(
      id: json['id']?.toString() ?? '',
      projectId: (json['projectId'] ?? json['project_id'] ?? '').toString(),
      projectName: projectName,
      category: json['category']?.toString() ?? 'Production Cost',
      description: json['description']?.toString() ?? '',
      executorName:
          (json['executorName'] ?? json['executor_name'])?.toString() ?? '-',
      unitPrice: unitPrice,
      quantity: quantity,
      frequency: frequency,
      period: _optString(json['period']),
      amount: amount,
      status: status,
      rejectionNote: _optString(json['rejectionNote'] ?? json['rejection_note']),
      statusNote: _optString(json['statusNote'] ?? json['status_note']),
      submittedAt: _parseDate(json['submittedAt'] ?? json['submitted_at']),
      approvedAt: _parseDate(json['approvedAt'] ?? json['approved_at']),
      approvedByName: approvedByName,
      createdByName: createdByName,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'projectId': projectId,
      'projectName': projectName,
      'category': category,
      'description': description,
      'executorName': executorName,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'frequency': frequency,
      'period': period,
      'amount': amount,
      'status': status.apiValue,
      'rejectionNote': rejectionNote,
      'statusNote': statusNote,
      'submittedAt': submittedAt?.toIso8601String(),
      'approvedAt': approvedAt?.toIso8601String(),
      'approvedByName': approvedByName,
      'createdByName': createdByName,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
