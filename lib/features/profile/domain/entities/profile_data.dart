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
    this.skills = const <String>[],
    this.position,
    this.bankName,
    this.accountNumber = '',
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
  final List<String> skills;
  final String? position;
  final String? bankName;
  final String accountNumber;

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
        skills,
        position,
        bankName,
        accountNumber,
        photo,
      ];
}
