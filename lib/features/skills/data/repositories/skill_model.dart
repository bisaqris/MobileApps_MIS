import '../../domain/entities/skill.dart';

class SkillModel extends Skill {
  const SkillModel({
    required super.id,
    required super.name,
    super.isActive,
    super.createdAt,
    super.updatedAt,
  });

  factory SkillModel.fromJson(Map<String, dynamic> json) {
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
    return SkillModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isActive: isActive,
      createdAt: _parseDate(json['createdAt'] ?? json['created_at']),
      updatedAt: _parseDate(json['updatedAt'] ?? json['updated_at']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  Map<String, dynamic> toCreateJson() => {'name': name, 'isActive': isActive};

  Map<String, dynamic> toUpdateJson() => {'name': name, 'isActive': isActive};

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'isActive': isActive,
        if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
        if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
      };
}
