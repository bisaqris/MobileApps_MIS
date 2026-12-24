import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_parse.dart';

/// Sebuah item baris pada invoice.
class InvoiceItem extends Equatable {
  const InvoiceItem({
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

  factory InvoiceItem.fromJson(Map<String, dynamic> json) => InvoiceItem(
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

/// Invoice (tagihan) suatu proyek.
class Invoice extends Equatable {
  const Invoice({
    required this.id,
    required this.projectId,
    required this.invoiceNumber,
    this.quotationId,
    this.status = 'DRAFT',
    this.statusNote,
    this.subtotal = 0,
    this.discountAmount = 0,
    this.taxPercent = 0,
    this.taxAmount = 0,
    this.amount = 0,
    this.dueDate,
    this.paymentInstruction,
    this.notes,
    this.downPayment = 0,
    this.paymentTermLabel,
    this.termsOfCondition = const [],
    this.createdAt,
    this.items = const [],
  });

  final String id;
  final String projectId;
  final String invoiceNumber;
  final String? quotationId;
  final String status;
  final String? statusNote;
  final double subtotal;
  final double discountAmount;
  final double taxPercent;
  final double taxAmount;
  final double amount;
  final String? dueDate;
  final String? paymentInstruction;
  final String? notes;
  final double downPayment;
  final String? paymentTermLabel;
  final List<String> termsOfCondition;
  final String? createdAt;
  final List<InvoiceItem> items;

  Map<String, dynamic> toJson() => {
        'projectId': projectId,
        if (quotationId != null) 'quotationId': quotationId,
        'invoiceNumber': invoiceNumber.trim(),
        if (dueDate != null) 'dueDate': dueDate,
        if (paymentInstruction != null) 'paymentInstruction': paymentInstruction,
        if (notes != null) 'notes': notes,
        if (discountAmount != 0) 'discountAmount': discountAmount,
        if (taxPercent != 0) 'taxPercent': taxPercent,
        if (taxAmount != 0) 'taxAmount': taxAmount,
        if (downPayment != 0) 'downPayment': downPayment,
        if (paymentTermLabel != null) 'paymentTermLabel': paymentTermLabel,
        if (termsOfCondition.isNotEmpty) 'termsOfCondition': termsOfCondition,
        'items': items.map((i) => i.toJson()).toList(),
      };

  factory Invoice.fromJson(Map<String, dynamic> json) => Invoice(
        id: parseJsonStringOr(json['id']),
        projectId: parseJsonStringOr(json['projectId']),
        invoiceNumber: parseJsonStringOr(json['invoiceNumber']),
        quotationId: parseJsonString(json['quotationId']),
        status: parseJsonStringOr(json['status'], fallback: 'DRAFT'),
        statusNote: parseJsonString(json['statusNote']),
        subtotal: parseJsonDouble(json['subtotal']),
        discountAmount: parseJsonDouble(json['discountAmount']),
        taxPercent: parseJsonDouble(json['taxPercent']),
        taxAmount: parseJsonDouble(json['taxAmount']),
        amount: parseJsonDouble(json['amount']),
        dueDate: parseJsonString(json['dueDate']),
        paymentInstruction: parseJsonString(json['paymentInstruction']),
        notes: parseJsonString(json['notes']),
        downPayment: parseJsonDouble(json['downPayment']),
        paymentTermLabel: parseJsonString(json['paymentTermLabel']),
        termsOfCondition: (json['termsOfCondition'] as List? ?? const [])
            .map((e) => e?.toString() ?? '')
            .where((e) => e.isNotEmpty)
            .toList(),
        createdAt: parseJsonString(json['createdAt']),
        items: (json['items'] as List? ?? [])
            .whereType<Map>()
            .map((e) => InvoiceItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );

  @override
  List<Object?> get props =>
      [id, projectId, invoiceNumber, quotationId, status, statusNote, subtotal,
        discountAmount, taxPercent, taxAmount, amount, dueDate, paymentInstruction,
        notes, downPayment, paymentTermLabel, termsOfCondition, createdAt, items];
}
