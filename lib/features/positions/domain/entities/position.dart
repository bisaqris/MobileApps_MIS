import 'package:equatable/equatable.dart';

class Position extends Equatable {
  const Position({
    required this.id,
    required this.name,
    this.description,
  });

  final String id;
  final String name;
  final String? description;

  factory Position.fromJson(Map<String, dynamic> json) {
    return Position(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] as String?) ?? '',
      description: json['description'] as String?,
    );
  }

  Map<String, dynamic> toPayload() => {
        'name': name,
        if (description != null && description!.isNotEmpty)
          'description': description,
      };

  @override
  List<Object?> get props => [id, name, description];
}
