import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/entities/user.dart';
import '../../../auth/presentation/providers/auth_notifier.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/emsifa_region.dart';
import '../../data/repositories/http_profile_repository.dart';
import '../../domain/entities/profile_data.dart';
import '../../domain/entities/profile_options.dart';
import '../../domain/entities/profile_region.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/repositories/region_repository.dart';

final profileUserProvider =
    Provider<User?>((ref) => ref.watch(currentUserProvider));

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return HttpProfileRepository(dio: dio);
});

final regionRepositoryProvider =
    Provider<RegionRepository>((ref) => EmsifaRegionRepository());

class ProfileController extends AsyncNotifier<ProfileData> {
  @override
  Future<ProfileData> build() => ref.watch(profileRepositoryProvider).fetch();

  Future<ProfileData> save(ProfileData data, {String? newPassword}) async {
    final repo = ref.read(profileRepositoryProvider);
    // Password tidak diubah lewat /auth/me; gunakan changePassword().
    final saved = await repo.save(data);
    state = AsyncData(saved);
    return saved;
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final repo = ref.read(profileRepositoryProvider);
    if (repo is HttpProfileRepository) {
      await repo.changePassword(oldPassword, newPassword);
      return;
    }
    throw Exception('Fitur ganti kata sandi tidak tersedia saat ini.');
  }

  Future<ProfileData> uploadAvatar(Uint8List bytes, {String filename = 'avatar.jpg'}) async {
    final repo = ref.read(profileRepositoryProvider);
    if (repo is HttpProfileRepository) {
      await repo.uploadAvatar(bytes, filename);
      final saved = await repo.fetch();
      state = AsyncData(saved);
      return saved;
    }
    throw Exception('Fitur unggah foto profil tidak tersedia saat ini.');
  }
}

final profileControllerProvider =
    AsyncNotifierProvider<ProfileController, ProfileData>(
        ProfileController.new);

final profileOptionsProvider = FutureProvider<ProfileOptions>(
  (ref) => ref.watch(profileRepositoryProvider).fetchOptions(),
);

final regionsProvider =
    FutureProvider.family<List<Region>, RegionQuery>((ref, query) {
  final repo = ref.watch(regionRepositoryProvider);
  return switch (query.level) {
    RegionLevel.province => repo.provinces(),
    RegionLevel.city => repo.cities(query.parentId!),
    RegionLevel.subdistrict => repo.subdistricts(query.parentId!),
    RegionLevel.village => repo.villages(query.parentId!),
  };
});

final profilePhotoProvider = Provider<Uint8List?>(
  (ref) =>
      ref.watch(profileControllerProvider.select((s) => s.valueOrNull?.photo)),
);
