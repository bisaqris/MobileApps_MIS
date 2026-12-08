import 'package:equatable/equatable.dart';

class Client extends Equatable {
  const Client({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.companyId,
    this.companyName,
    this.address,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String? companyId;
  final String? companyName;
  final String? address;

  @override
  List<Object?> get props => [
        id,
        name,
        email,
        phone,
        companyId,
        companyName,
        address,
      ];
}
