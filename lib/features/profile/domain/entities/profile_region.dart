import 'package:equatable/equatable.dart';

class Region extends Equatable {
  const Region({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

enum RegionLevel { province, city, subdistrict, village }

class RegionQuery extends Equatable {
  const RegionQuery(this.level, [this.parentId]);

  static const provinces = RegionQuery(RegionLevel.province);

  final RegionLevel level;
  final String? parentId;

  @override
  List<Object?> get props => [level, parentId];
}
