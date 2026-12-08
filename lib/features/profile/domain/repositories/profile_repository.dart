import '../entities/profile_data.dart';
import '../entities/profile_options.dart';

class ProfileFailure implements Exception {
  const ProfileFailure(this.message);

  final String message;

  @override
  String toString() => 'ProfileFailure: $message';
}

abstract interface class ProfileRepository {
  Future<ProfileData> fetch();

  Future<ProfileOptions> fetchOptions();

  Future<ProfileData> save(ProfileData data, {String? newPassword});
}
