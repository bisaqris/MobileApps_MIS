import '../entities/profile_region.dart';

abstract interface class RegionRepository {
  Future<List<Region>> provinces();
  Future<List<Region>> cities(String provinceId);
  Future<List<Region>> subdistricts(String cityId);
  Future<List<Region>> villages(String subdistrictId);
}
