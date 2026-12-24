import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/profile_data.dart';
import '../../domain/entities/profile_options.dart';
import '../../domain/repositories/profile_repository.dart';

class HttpProfileRepository implements ProfileRepository {
  HttpProfileRepository({required this.dio});

  final Dio dio;

  @override
  Future<ProfileData> fetch() async {
    try {
      final response = await dio.get<dynamic>(ApiEndpoints.me);
      final payload = unwrapApiData(response.data);
      if (payload is! Map<String, dynamic>) {
        throw Exception('Format response profil tidak valid.');
      }
      return _profileMapToData(payload);
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal memuat profil. Coba login kembali.'),
      );
    }
  }

  @override
  Future<ProfileOptions> fetchOptions() async {
    try {
      final results = await Future.wait<dynamic>([
        dio.get<dynamic>(ApiEndpoints.positions),
        dio.get<dynamic>(ApiEndpoints.manpowerSkills, queryParameters: {'active': true}),
      ]);

      final positions = _extractNameList(results[0].data);
      final skills = _extractSkillNameList(results[1].data);

      return ProfileOptions(
        skills: skills.isEmpty
            ? const ['Leadership', 'Management', 'Marketing', 'Project Manager', 'Cameraman']
            : skills,
        positions: positions.isEmpty
            ? const ['BOD', 'Finance', 'Sales', 'Production']
            : positions,
        banks: const [
          'Bank Central Asia',
          'Bank Mandiri',
          'Bank Negara Indonesia',
          'Bank Rakyat Indonesia',
          'Bank Syariah Indonesia',
          'CIMB Niaga',
          'Bank Permata',
          'Bank Danamon',
          'Bank Jago',
          'SeaBank',
        ],
      );
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(e, fallback: 'Gagal memuat opsi profil.'));
    }
  }

  @override
  Future<ProfileData> save(ProfileData data, {String? newPassword}) async {
    try {
      if (newPassword != null && newPassword.isNotEmpty) {
        throw Exception('Gunakan changePassword() untuk mengganti password.');
      }

      final payload = await _dataToProfileMap(data);
      final response = await dio.patch<dynamic>(ApiEndpoints.me, data: payload);
      final result = unwrapApiData(response.data);
      if (result is Map<String, dynamic>) {
        return _profileMapToData(result);
      }
      return await fetch();
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal menyimpan profil. Cek inputan dan coba lagi.'),
      );
    }
  }

  /// Change password via PATCH /auth/me/password
  Future<void> changePassword(String oldPassword, String newPassword) async {
    try {
      await dio.patch<dynamic>(
        ApiEndpoints.mePassword,
        data: {'oldPassword': oldPassword, 'newPassword': newPassword},
      );
    } on DioException catch (e) {
      throw Exception(
        extractApiErrorMessage(e, fallback: 'Gagal mengganti kata sandi. Kata sandi lama mungkin salah.'),
      );
    }
  }

  /// Upload avatar via POST /auth/me/avatar (multipart/form-data)
  /// [fileBytes] adalah bytes gambar, [fileName] adalah nama file asli.
  Future<void> uploadAvatar(Uint8List fileBytes, String fileName) async {
    const maxBytes = 2 * 1024 * 1024;
    if (fileBytes.length > maxBytes) {
      throw Exception('Ukuran foto maksimal 2 MB.');
    }
    final mime = _guessMime(fileName);
    const allowedMimes = {'image/jpeg', 'image/png', 'image/webp', 'image/gif'};
    if (mime.isEmpty || !allowedMimes.contains(mime)) {
      throw Exception('Format foto harus JPG, PNG, WEBP, atau GIF.');
    }

    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          fileBytes,
          filename: fileName,
        ),
      });
      // Jangan set Content-Type manual; Dio akan menambahkan boundary multipart.
      await dio.post<dynamic>(ApiEndpoints.meAvatar, data: formData);
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(e, fallback: 'Gagal unggah foto profil. Coba lagi.'));
    }
  }

  Future<void> deleteAvatar() async {
    try {
      await dio.delete<dynamic>(ApiEndpoints.meAvatar);
    } on DioException catch (e) {
      throw Exception(extractApiErrorMessage(e, fallback: 'Gagal menghapus foto profil.'));
    }
  }

  // ===== Mapping helpers =====

  ProfileData _profileMapToData(Map<String, dynamic> map) {
    final rawPosition = map['position'];
    String? positionName;
    String? positionId;
    if (rawPosition is Map) {
      positionName = rawPosition['name']?.toString();
      positionId = rawPosition['id']?.toString();
    } else if (rawPosition is String && rawPosition.trim().isNotEmpty) {
      positionName = rawPosition.trim();
    }
    positionId ??= map['positionId']?.toString();

    final rawSkills = map['skills'];
    final List<String> skillsList = <String>[];
    final List<String> skillIds = <String>[];
    if (rawSkills is List) {
      for (final entry in rawSkills) {
        if (entry is Map) {
          final skillMap = entry['skill'] is Map ? entry['skill'] as Map : entry;
          final name = skillMap['name']?.toString().trim() ?? '';
          final id = (skillMap['id'] ?? entry['skillId'] ?? entry['id'])?.toString();
          if (name.isNotEmpty) skillsList.add(name);
          if (id != null && id.isNotEmpty) skillIds.add(id);
        } else if (entry is String && entry.trim().isNotEmpty) {
          skillsList.add(entry.trim());
        }
      }
    }

    final photo = _decodeAvatar(map['avatarUrl'] ?? map['avatar_url']);

    return ProfileData(
      name: (map['name'] ?? '').toString(),
      email: (map['email'] ?? '').toString(),
      dateOfBirth: _parseDate(map['dateOfBirth']),
      phone: (map['phone'] ?? '').toString(),
      province: _nullableString(map['province']),
      city: _nullableString(map['city']),
      subdistrict: _nullableString(map['subdistrict']),
      village: _nullableString(map['village']),
      detailAddress: (map['detailAddress'] ?? map['address'] ?? '').toString(),
      country: _nullableString(map['country']),
      postalCode: (map['postalCode'] ?? '').toString(),
      skills: skillsList,
      skillIds: skillIds,
      position: positionName,
      positionId: positionId,
      bankName: _nullableString(map['bankName']),
      accountNumber: (map['bankAccountNo'] ?? map['accountNumber'] ?? '').toString(),
      accountHolder: (map['accountHolder'] ?? '').toString(),
      photo: photo,
    );
  }

  Future<Map<String, dynamic>> _dataToProfileMap(ProfileData data) async {
    final payload = <String, dynamic>{
      'name': data.name.trim(),
      'email': data.email.trim(),
      'phone': data.phone.trim(),
      'detailAddress': data.detailAddress.trim(),
      'country': _nullIfEmpty(data.country),
      'postalCode': _nullIfEmpty(data.postalCode),
      'province': _nullIfEmpty(data.province),
      'city': _nullIfEmpty(data.city),
      'subdistrict': _nullIfEmpty(data.subdistrict),
      'village': _nullIfEmpty(data.village),
      'bankName': _nullIfEmpty(data.bankName),
      'bankAccountNo': _nullIfEmpty(data.accountNumber),
      'accountHolder': _nullIfEmpty(data.accountHolder),
    };

    if (data.dateOfBirth != null) {
      final d = data.dateOfBirth!;
      payload['dateOfBirth'] =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    }

    // Resolve position: prefer known id, fallback by name.
    final positionId = (data.positionId != null && data.positionId!.trim().isNotEmpty)
        ? data.positionId!.trim()
        : await _resolvePositionId((data.position ?? '').trim());
    if (positionId != null && positionId.isNotEmpty) {
      payload['positionId'] = positionId;
    }

    // Resolve skills: prefer known ids, fallback by names.
    if (data.skillIds.isNotEmpty) {
      payload['skillIds'] = data.skillIds;
    } else if (data.skills.isNotEmpty) {
      final skillIds = await _resolveSkillIds(data.skills);
      payload['skillIds'] = skillIds;
    } else {
      payload['skillIds'] = <String>[];
    }

    return payload;
  }

  Future<String?> _resolvePositionId(String name) async {
    try {
      final res = await dio.get<dynamic>(ApiEndpoints.positions);
      final list = _extractList(res.data);
      for (final item in list) {
        if (item is Map && item['name']?.toString().trim().toLowerCase() == name.toLowerCase()) {
          return item['id']?.toString();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<String>> _resolveSkillIds(List<String> names) async {
    try {
      final res = await dio.get<dynamic>(ApiEndpoints.manpowerSkills);
      final list = _extractList(res.data);
      final byName = <String, String>{};
      for (final item in list) {
        if (item is Map) {
          final n = item['name']?.toString().trim().toLowerCase();
          final id = item['id']?.toString();
          if (n != null && n.isNotEmpty && id != null && id.isNotEmpty) {
            byName[n] = id;
          }
        }
      }
      final ids = <String>[];
      for (final name in names) {
        final id = byName[name.trim().toLowerCase()];
        if (id != null) ids.add(id);
      }
      return ids;
    } catch (_) {
      return const <String>[];
    }
  }

  List<dynamic> _extractList(dynamic body) {
    final data = unwrapApiData(body);
    if (data is List) return data;
    if (data is Map && data['data'] is List) return data['data'] as List;
    return const [];
  }

  List<String> _extractNameList(dynamic body) {
    final list = _extractList(body);
    final names = <String>[];
    for (final item in list) {
      if (item is Map) {
        final name = item['name']?.toString().trim();
        if (name != null && name.isNotEmpty) names.add(name);
      } else if (item is String && item.trim().isNotEmpty) {
        names.add(item.trim());
      }
    }
    return names;
  }

  List<String> _extractSkillNameList(dynamic body) {
    final list = _extractList(body);
    final names = <String>[];
    for (final item in list) {
      if (item is Map) {
        // Support {id,name} or {skill:{id,name}}
        final skillMap = item['skill'] is Map ? item['skill'] as Map : item;
        final name = skillMap['name']?.toString().trim();
        if (name != null && name.isNotEmpty) names.add(name);
      } else if (item is String && item.trim().isNotEmpty) {
        names.add(item.trim());
      }
    }
    return names;
  }

  Uint8List? _decodeAvatar(dynamic value) {
    if (value is! String) return null;
    final raw = value.trim();
    if (raw.isEmpty) return null;
    // Backend stores data URL (data:image/jpeg;base64,...) or raw base64.
    final commaIndex = raw.indexOf(',');
    final base64Part = raw.startsWith('data:') && commaIndex != -1
        ? raw.substring(commaIndex + 1)
        : raw;
    try {
      return base64Decode(base64Part);
    } catch (_) {
      return null;
    }
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    final s = value.toString().trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s)?.toLocal();
  }

  String? _nullableString(dynamic value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  String? _nullIfEmpty(String? value) {
    if (value == null) return null;
    final s = value.trim();
    return s.isEmpty ? null : s;
  }

  String _guessMime(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    switch (ext) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        return '';
    }
  }
}