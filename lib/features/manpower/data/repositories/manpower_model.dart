import '../../domain/entities/manpower.dart';

class ManpowerModel extends Manpower {
  const ManpowerModel({
    required super.id,
    required super.name,
    required super.role,
    super.positionId,
    super.email,
    required super.phone,
    super.skills = const [],
    super.skillIds = const [],
    super.employmentStatus = EmploymentStatus.freelance,
    super.standardRate,
    super.createdAt,
  });

  factory ManpowerModel.fromEntity(Manpower m) {
    return ManpowerModel(
      id: m.id,
      name: m.name,
      role: m.role,
      positionId: m.positionId,
      email: m.email,
      phone: m.phone,
      skills: m.skills,
      skillIds: m.skillIds,
      employmentStatus: m.employmentStatus,
      standardRate: m.standardRate,
      createdAt: m.createdAt,
    );
  }

  factory ManpowerModel.fromJson(Map<String, dynamic> json) {
    String role = '-';
    if (json['positionRef'] is Map && json['positionRef']['name'] != null) {
      role = json['positionRef']['name'].toString();
    } else if (json['position'] != null &&
        json['position'].toString().trim().isNotEmpty) {
      role = json['position'].toString();
    } else if (json['role'] != null &&
        json['role'].toString().trim().isNotEmpty) {
      role = json['role'].toString();
    }

    final parsedSkills = <String>[];
    final parsedSkillIds = <String>[];
    if (json['skills'] is List) {
      for (final entry in (json['skills'] as List)) {
        if (entry is Map) {
          if (entry['skill'] is Map) {
            final skillMap = entry['skill'] as Map;
            final sName = skillMap['name']?.toString().trim() ?? '';
            final sId = skillMap['id']?.toString().trim() ?? '';
            if (sName.isNotEmpty) parsedSkills.add(sName);
            if (sId.isNotEmpty) parsedSkillIds.add(sId);
          } else if (entry['name'] != null) {
            final sName = entry['name'].toString().trim();
            final sId = entry['id']?.toString().trim() ?? '';
            if (sName.isNotEmpty) parsedSkills.add(sName);
            if (sId.isNotEmpty) parsedSkillIds.add(sId);
          }
        } else if (entry is String && entry.trim().isNotEmpty) {
          parsedSkills.add(entry.trim());
        }
      }
    }

    if (parsedSkills.isEmpty && json['skill'] is String) {
      final rawSkill = (json['skill'] as String).trim();
      if (rawSkill.isNotEmpty) {
        parsedSkills.addAll(
          rawSkill
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty),
        );
      }
    }

    final rawEmployment =
        (json['employmentStatus'] ?? json['employment_status'] ?? '')
            .toString()
            .toUpperCase();
    final employmentStatus = switch (rawEmployment) {
      'FULLTIME' || 'FULL_TIME' => EmploymentStatus.fulltime,
      'PART_TIME' || 'PARTTIME' => EmploymentStatus.partTime,
      'INTERNSHIP' || 'INTERN' => EmploymentStatus.internship,
      _ => EmploymentStatus.freelance,
    };

    final rawRate = json['standardRate'] ?? json['standard_rate'];
    final standardRate =
        rawRate != null ? num.tryParse(rawRate.toString())?.toInt() : null;

    final rawCreatedAt = json['createdAt'] ?? json['created_at'];
    final createdAt =
        rawCreatedAt != null ? DateTime.tryParse(rawCreatedAt.toString()) : null;

    return ManpowerModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      role: role,
      positionId: (json['positionId'] ?? json['position_id'])?.toString(),
      email: json['email']?.toString(),
      phone: json['phone']?.toString() ?? '-',
      skills: parsedSkills,
      skillIds: parsedSkillIds,
      employmentStatus: employmentStatus,
      standardRate: standardRate,
      createdAt: createdAt,
    );
  }

  /// Sesuai `UpsertManpowerDto`. `skill` selalu dikirim (string kosong untuk
  /// mengosongkan); relasi skill master disinkronkan lewat `PUT /:id/skills`.
  Map<String, dynamic> toUpsertJson() {
    return {
      'name': name.trim(),
      if (role.trim().isNotEmpty) 'position': role.trim(),
      if (positionId != null && positionId!.isNotEmpty)
        'positionId': positionId,
      'email': (email == null || email!.trim().isEmpty) ? null : email!.trim(),
      if (phone.trim().isNotEmpty) 'phone': phone.trim(),
      'skill': skills.join(', '),
      'employmentStatus': employmentStatus.apiValue,
      if (standardRate != null && standardRate! >= 0)
        'standardRate': standardRate,
    };
  }
}
