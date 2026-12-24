import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_parse.dart';

/// Status pengajuan biaya produksi (backend enum StatusBiaya).
class CostStatus {
  static const pending = 'PENDING';
  static const approved = 'APPROVED';
  static const rejected = 'REJECTED';

  static final labels = {
    pending: 'Menunggu',
    approved: 'Disetujui',
    rejected: 'Ditolak',
  };

  static bool canSubmit(String? status) =>
      status == null || status == 'PENDING';

  /// Hanya PENDING yang bisa submit/approve/reject (approved tidak bisa diubah).
  static bool isOpen(String? status) => status != approved;
}

/// Baris biaya produksi (backend: ProductionCost).
class ProductionCost extends Equatable {
  const ProductionCost({
    required this.id,
    required this.projectId,
    required this.category,
    this.description,
    this.executorName,
    required this.unitPrice,
    this.quantity = 1,
    this.frequency = 1,
    this.period,
    this.amount = 0,
    this.status = CostStatus.pending,
    this.submittedAt,
    this.approvedAt,
    this.approvedByName,
    this.rejectionNote,
    this.statusNote,
  });

  final String id;
  final String projectId;
  final String category;
  final String? description;
  final String? executorName;
  final double unitPrice;
  final int quantity;
  final int frequency;
  final String? period;
  final double amount;
  final String status;
  final String? submittedAt;
  final String? approvedAt;
  final String? approvedByName;
  final String? rejectionNote;
  final String? statusNote;

  factory ProductionCost.fromJson(Map<String, dynamic> json) => ProductionCost(
        id: parseJsonStringOr(json['id']),
        projectId: parseJsonStringOr(json['projectId']),
        category: parseJsonStringOr(json['category']),
        description: parseJsonString(json['description']),
        executorName: parseJsonString(json['executorName']),
        unitPrice: parseJsonDouble(json['unitPrice'] ?? json['unit_price']),
        quantity: parseJsonInt(json['quantity'], fallback: 1),
        frequency: parseJsonInt(json['frequency'], fallback: 1),
        period: parseJsonString(json['period']),
        amount: parseJsonDouble(json['amount']),
        status: parseJsonStringOr(json['status'], fallback: 'PENDING'),
        submittedAt: parseJsonString(json['submittedAt']),
        approvedAt: parseJsonString(json['approvedAt']),
        approvedByName: _nameOf(json['approvedBy']),
        rejectionNote: parseJsonString(json['rejectionNote']),
        statusNote: parseJsonString(json['statusNote']),
      );

  static String? _nameOf(dynamic v) {
    if (v is Map) return (v['name'] ?? v['fullName'])?.toString();
    return null;
  }

  /// Payload create (mencakup `projectId` — backend CreateProductionCostDto wajib UUID).
  /// Menghindari `id`, status, dsb.
  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'category': category,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'frequency': frequency,
        if (description != null && description!.isNotEmpty)
          'description': description,
        if (executorName != null && executorName!.isNotEmpty)
          'executorName': executorName,
        if (period != null && period!.isNotEmpty) 'period': period,
      };

  /// Payload update — backend UpdateProductionCostDto tidak memakai `projectId`.
  Map<String, dynamic> toUpdateJson() => {
        'category': category,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'frequency': frequency,
        if (description != null && description!.isNotEmpty)
          'description': description,
        if (executorName != null && executorName!.isNotEmpty)
          'executorName': executorName,
        if (period != null && period!.isNotEmpty) 'period': period,
      };

  @override
  List<Object?> get props => [
        id,
        projectId,
        category,
        description,
        executorName,
        unitPrice,
        quantity,
        frequency,
        period,
        amount,
        status,
        submittedAt,
        approvedAt,
        approvedByName,
        rejectionNote,
        statusNote,
      ];
}
