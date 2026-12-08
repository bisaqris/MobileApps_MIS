import '../../domain/entities/client.dart';

class ClientModel extends Client {
  const ClientModel({
    required super.id,
    required super.name,
    required super.email,
    required super.phone,
    super.companyId,
    super.companyName,
    super.address,
  });

  factory ClientModel.fromJson(Map<String, dynamic> json) {
    final company = json['company'] as Map<String, dynamic>?;
    return ClientModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      companyId: (json['companyClientId'] ?? json['company_client_id'] ?? company?['id'])?.toString(),
      companyName: (company?['name'] ?? json['companyName']) as String?,
      address: json['address'] as String?,
    );
  }

  Map<String, dynamic> toPayload() => {
        'name': name,
        'email': email,
        'phone': phone,
        if (companyId != null && companyId!.isNotEmpty) 'companyClientId': companyId,
        if (address != null && address!.isNotEmpty) 'address': address,
      };
}
