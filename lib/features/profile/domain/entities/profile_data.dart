import 'dart:typed_data';

import 'package:equatable/equatable.dart';

class ProfileData extends Equatable {
  const ProfileData({
    required this.name,
    required this.email,
    this.dateOfBirth,
    this.phone = '',
    this.province,
    this.city,
    this.subdistrict,
    this.village,
    this.detailAddress = '',
    this.country,
    this.postalCode = '',
    this.skills = const <String>[],
    this.skillIds = const <String>[],
    this.position,
    this.positionId,
    this.bankName,
    this.accountNumber = '',
    this.accountHolder = '',
    this.photo,
  });

  final String name;
  final String email;
  final DateTime? dateOfBirth;
  final String phone;
  final String? province;
  final String? city;
  final String? subdistrict;
  final String? village;
  final String detailAddress;
  final String? country;
  final String postalCode;
  final List<String> skills;
  final List<String> skillIds;
  final String? position;
  final String? positionId;
  final String? bankName;
  final String accountNumber;
  final String accountHolder;

  final Uint8List? photo;

  @override
  List<Object?> get props => [
        name,
        email,
        dateOfBirth,
        phone,
        province,
        city,
        subdistrict,
        village,
        detailAddress,
        country,
        postalCode,
        skills,
        skillIds,
        position,
        positionId,
        bankName,
        accountNumber,
        accountHolder,
        photo,
      ];
}
