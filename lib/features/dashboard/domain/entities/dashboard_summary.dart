import 'package:equatable/equatable.dart';

class DashboardChartPoint extends Equatable {
  const DashboardChartPoint({
    required this.label,
    required this.contractValue,
    this.fullName,
  });

  /// Label pendek untuk sumbu grafik (maks. 2 baris).
  final String label;

  /// Nama lengkap proyek untuk tooltip.
  final String? fullName;
  final int contractValue;

  @override
  List<Object?> get props => [label, fullName, contractValue];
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

class ProjectCounts extends Equatable {
  const ProjectCounts({
    required this.total,
    required this.byCategory,
    required this.byStatus,
  });

  final int total;
  final Map<String, int> byCategory;
  final Map<String, int> byStatus;

  factory ProjectCounts.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['byStatus'];
    final rawCategory = json['byCategory'];
    return ProjectCounts(
      total: _toInt(json['total']),
      byStatus: rawStatus is Map
          ? rawStatus.map((k, v) => MapEntry('$k', _toInt(v)))
          : const {},
      byCategory: rawCategory is Map
          ? rawCategory.map((k, v) => MapEntry('$k', _toInt(v)))
          : const {},
    );
  }

  static int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.round();
    return num.tryParse(v.toString())?.round() ?? 0;
  }

  @override
  List<Object?> get props => [total, byStatus, byCategory];
}

class DashboardCalendarEvent extends Equatable {
  const DashboardCalendarEvent({
    required this.id,
    required this.title,
    required this.date,
    this.category = '',
    this.status = '',
    this.type = '',
    this.contractValue,
  });

  final String id;
  final String title;
  final DateTime date;
  final String category;
  final String status;
  final String type;
  final int? contractValue;

  factory DashboardCalendarEvent.fromJson(Map<String, dynamic> json) {
    final rawDate =
        (json['date'] ?? json['eventDate'] ?? json['startDate'] ?? '')
            .toString();
    final parsedDate = DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now();

    return DashboardCalendarEvent(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? json['projectName'] ?? 'Event')
          .toString(),
      date: DateTime(parsedDate.year, parsedDate.month, parsedDate.day),
      category: (json['category'] ?? '').toString(),
      status: (json['status'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      contractValue: _parseIntNullable(json['contractValue']),
    );
  }

  static int? _parseIntNullable(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.round();
    return num.tryParse(v.toString())?.round();
  }

  @override
  List<Object?> get props => [
        id,
        title,
        date,
        category,
        status,
        type,
        contractValue,
      ];
}
