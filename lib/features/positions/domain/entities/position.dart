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
    final rawActive = json['isActive'];
    final bool isActive;
    if (rawActive is bool) {
      isActive = rawActive;
    } else if (rawActive == null) {
      isActive = true;
    } else {
      final v = rawActive.toString().trim().toLowerCase();
      isActive = !(v == 'false' || v == '0');
    }
    return Position(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      isActive: isActive,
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
