import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../data/repositories/emsifa_region.dart';
import '../../data/repositories/mock_profile_repository.dart';
import '../../domain/entities/profile_data.dart';
import '../../domain/entities/profile_options.dart';
import '../../domain/entities/profile_region.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/region_repository.dart';

final profileUserProvider = Provider<User?>((ref) => ref.watch(currentUserProvider));

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final user = ref.watch(profileUserProvider);
  return MockProfileRepository(
    name: user?.name ?? '',
    email: user?.email ?? '',
  );
});

final regionRepositoryProvider = Provider<RegionRepository>((ref) => EmsifaRegionRepository());

class ProfileController extends AsyncNotifier<ProfileData> {
  @override
  Future<ProfileData> build() => ref.watch(profileRepositoryProvider).fetch();

  Future<ProfileData> save(ProfileData data, {String? newPassword}) async {
    final saved = await ref.read(profileRepositoryProvider).save(data, newPassword: newPassword);
    state = AsyncData(saved);
    return saved;
  }
}

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, ProfileData>(ProfileController.new);

final profileOptionsProvider = FutureProvider<ProfileOptions>(
  (ref) => ref.watch(profileRepositoryProvider).fetchOptions(),
);

final regionsProvider = FutureProvider.family<List<Region>, RegionQuery>((ref, query) {
  final repo = ref.watch(regionRepositoryProvider);
  return switch (query.level) {
    RegionLevel.province => repo.provinces(),
    RegionLevel.city => repo.cities(query.parentId!),
    RegionLevel.subdistrict => repo.subdistricts(query.parentId!),
    RegionLevel.village => repo.villages(query.parentId!),
  };
});

final profilePhotoProvider = Provider<Uint8List?>(
  (ref) => ref.watch(profileControllerProvider.select((s) => s.valueOrNull?.photo)),
);
