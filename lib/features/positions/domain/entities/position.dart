import 'package:equatable/equatable.dart';

class Position extends Equatable {
  const Position({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  final String id;
  final String name;
  final bool isActive;

  factory Position.fromJson(Map<String, dynamic> json) {
    return Position(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] as String?) ?? '',
      isActive: json['isActive'] is bool ? json['isActive'] as bool : true,
    );
  }

  /// Sesuai `CreatePositionDto`/`UpdatePositionDto`: hanya `name` & `isActive`
  /// (backend menolak field `description`).
  Map<String, dynamic> toPayload() => {
        'name': name.trim(),
        'isActive': isActive,
      };

  @override
  List<Object?> get props => [id, name, isActive];
}
