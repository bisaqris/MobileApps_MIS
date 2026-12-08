import 'package:equatable/equatable.dart';

class DashboardChartPoint extends Equatable {
  const DashboardChartPoint({
    required this.label,
    required this.contractValue,
    required this.paidValue,
    required this.costValue,
  });

  final String label;
  final int contractValue;
  final int paidValue;
  final int costValue;

  @override
  List<Object?> get props => [label, contractValue, paidValue, costValue];
}

class DashboardSummary extends Equatable {
  const DashboardSummary({
    required this.totalContract,
    required this.totalPaid,
    required this.restOfBill,
    required this.totalProjectCost,
    required this.financialSeries,
  });

  final int totalContract;
  final int totalPaid;
  final int restOfBill;
  final int totalProjectCost;
  final List<DashboardChartPoint> financialSeries;

  @override
  List<Object?> get props => [
        totalContract,
        totalPaid,
        restOfBill,
        totalProjectCost,
        financialSeries,
      ];
}

class DashboardCalendarEvent extends Equatable {
  const DashboardCalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    this.category = '',
    this.status = '',
    this.contractValue,
  });

  final String id;
  final String title;
  final DateTime date;
  final String category;
  final String status;
  final int? contractValue;

  factory DashboardCalendarEvent.fromJson(Map<String, dynamic> json) {
    final rawDate =
        (json['eventDate'] ?? json['date'] ?? json['startDate'] ?? '')
            .toString();
    final parsedDate = DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now();

    return DashboardCalendarEvent(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? json['projectName'] ?? 'Event')
          .toString(),
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      category: (json['category'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      contractValue: _parseIntNullable(json['contractValue']),
    );
  }

  static int? _parseIntNullable(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.round();
    return num.tryParse(v.toString())?.round();
  }

  @override
  List<Object?> get props =>
      [id, title, date, category, status, contractValue];
}
