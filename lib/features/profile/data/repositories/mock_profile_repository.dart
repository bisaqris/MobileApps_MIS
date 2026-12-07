import '../../domain/entities/profile_data.dart';
import '../../domain/entities/profile_options.dart';
import '../../domain/repositories/profile_repository.dart';

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository({String name = '', String email = '', String? position})
      : _data = ProfileData(
          name: name,
          email: email,
          dateOfBirth: DateTime(2000, 1, 10),
          phone: '081234567890',
          province: 'Jawa Timur',
          city: 'Kota Surabaya',
          subdistrict: 'Gubeng',
          village: 'Airlangga',
          detailAddress: 'Jl. Dharmawangsa No.74',
          skills: const ['Leadership', 'Management'],
          position: position,
          bankName: 'Bank Central Asia',
          accountNumber: '7265189474',
        );

  ProfileData _data;

  @override
  Future<ProfileData> fetch() async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return _data;
  }

  @override
  Future<ProfileOptions> fetchOptions() async => const ProfileOptions(
        skills: [
          'Leadership',
          'Management',
          'Marketing',
          'Project Manager',
          'Cameraman',
          'Video Editor',
          'Motion Graphic',
          'Switcher Operator',
          'Visual Jockey',
        ],
        positions: ['BOD', 'Finance', 'Sales', 'Production'],
        banks: [
          'Bank Central Asia',
          'Bank Mandiri',
          'Bank Negara Indonesia',
          'Bank Rakyat Indonesia',
          'Bank Syariah Indonesia',
          'Bank Tabungan Negara',
          'CIMB Niaga',
          'Bank Permata',
          'Bank Danamon',
          'Bank Jago',
          'SeaBank',
        ],
      );

  @override
  Future<ProfileData> save(ProfileData data, {String? newPassword}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    _data = data;
    return _data;
  }
}
