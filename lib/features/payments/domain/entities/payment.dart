import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_parse.dart';

double _toDouble(dynamic v) => parseJsonDouble(v);

/// Riwayat pembayaran satu proyek.
class Payment extends Equatable {
  const Payment({
    required this.id,
    required this.projectId,
    required this.amount,
    this.paymentMethod,
    this.bankTo,
    this.bankAccount,
    this.note,
    this.paidAt,
    this.createdAt,
    this.createdBy,
  });

  final String id;
  final String projectId;
  final double amount;
  final String? paymentMethod;
  final String? bankTo;
  final String? bankAccount;
  final String? note;
  final String? paidAt;
  final String? createdAt;
  final Map<String, dynamic>? createdBy;

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
        id: parseJsonStringOr(json['id']),
        projectId: parseJsonStringOr(json['projectId']),
        amount: _toDouble(json['amount']),
        paymentMethod: parseJsonString(json['paymentMethod']),
        bankTo: parseJsonString(json['bankTo']),
        bankAccount: parseJsonString(json['bankAccount']),
        note: parseJsonString(json['note']),
        paidAt: parseJsonString(json['paidAt']),
        createdAt: parseJsonString(json['createdAt']),
        createdBy: json['createdBy'] is Map
            ? Map<String, dynamic>.from(json['createdBy'] as Map)
            : null,
      );

  @override
  List<Object?> get props => [
        id,
        projectId,
        amount,
        paymentMethod,
        bankTo,
        bankAccount,
        note,
        paidAt,
        createdAt,
        createdBy
      ];
}

/// Ringkasan pembayaran proyek (dari backend /projects/:projectId/payments).
class PaymentSummary extends Equatable {
  const PaymentSummary({
    required this.contractValue,
    required this.totalPaid,
    required this.restOfBill,
  });

  final double contractValue;
  final double totalPaid;
  final double restOfBill;

  factory PaymentSummary.fromJson(Map<String, dynamic> json) => PaymentSummary(
        contractValue: _toDouble(json['contractValue']),
        totalPaid: _toDouble(json['totalPaid']),
        restOfBill: _toDouble(json['restOfBill']),
      );

  @override
  List<Object?> get props => [contractValue, totalPaid, restOfBill];
}
