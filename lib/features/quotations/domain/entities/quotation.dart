import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_parse.dart';

/// Sebuah item baris pada quotation.
class QuotationItem extends Equatable {
  const QuotationItem({
    this.id,
    required this.item,
    this.description,
    required this.unitPrice,
    required this.quantity,
    this.frequency = 1,
    this.period,
    this.subTotal,
  });

  final String? id;
  final String item;
  final String? description;
  final double unitPrice;
  final int quantity;
  final int frequency;
  final String? period;
  final double? subTotal;

  double get lineTotal => subTotal ?? (unitPrice * quantity * frequency);

  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'item': item,
        if (description != null) 'description': description,
        'unitPrice': unitPrice,
        'quantity': quantity,
        if (frequency != 1) 'frequency': frequency,
        if (period != null) 'period': period,
      };

  factory QuotationItem.fromJson(Map<String, dynamic> json) => QuotationItem(
        id: parseJsonString(json['id']),
        item: parseJsonStringOr(json['item']),
        description: parseJsonString(json['description']),
        unitPrice: parseJsonDouble(json['unitPrice']),
        quantity: parseJsonInt(json['quantity'], fallback: 1),
        frequency: parseJsonInt(json['frequency'], fallback: 1),
        period: parseJsonString(json['period']),
        subTotal: parseJsonDouble(json['subTotal']),
      );

  @override
  List<Object?> get props =>
      [id, item, description, unitPrice, quantity, frequency, period, subTotal];
}

/// Quotation (penawaran) suatu proyek.
class Quotation extends Equatable {
  const Quotation({
    required this.id,
    required this.projectId,
    required this.quotationNumber,
    this.status = 'DRAFT',
    this.statusNote,
    this.subtotal = 0,
    this.discountPercent = 0,
    this.discountAmount = 0,
    this.taxAmount = 0,
    this.totalValue = 0,
    this.notes,
    this.createdAt,
    this.items = const [],
  });

  final String id;
  final String projectId;
  final String quotationNumber;
  final String status;
  final String? statusNote;
  final double subtotal;
  final double discountPercent;
  final double discountAmount;
  final double taxAmount;
  final double totalValue;
  final String? notes;
  final String? createdAt;
  final List<QuotationItem> items;

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        'quotationNumber': quotationNumber,
        if (discountPercent != 0) 'discountPercent': discountPercent,
        if (discountAmount != 0) 'discountAmount': discountAmount,
        if (taxAmount != 0) 'taxAmount': taxAmount,
        if (notes != null) 'notes': notes,
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory Quotation.fromJson(Map<String, dynamic> json) => Quotation(
        id: parseJsonStringOr(json['id']),
        projectId: parseJsonStringOr(json['projectId']),
        quotationNumber: parseJsonStringOr(json['quotationNumber']),
        status: parseJsonStringOr(json['status'], fallback: 'DRAFT'),
        statusNote: parseJsonString(json['statusNote']),
        subtotal: parseJsonDouble(json['subtotal']),
        discountPercent: parseJsonDouble(json['discountPercent']),
        discountAmount: parseJsonDouble(json['discountAmount']),
        taxAmount: parseJsonDouble(json['taxAmount']),
        totalValue: parseJsonDouble(json['totalValue']),
        notes: parseJsonString(json['notes']),
        createdAt: parseJsonString(json['createdAt']),
        items: (json['items'] as List? ?? [])
            .whereType<Map>()
            .map((e) => QuotationItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );

  @override
  List<Object?> get props => [
        id,
        projectId,
        quotationNumber,
        status,
        statusNote,
        subtotal,
        discountPercent,
        discountAmount,
        taxAmount,
        totalValue,
        notes,
        createdAt,
        items
      ];
}
