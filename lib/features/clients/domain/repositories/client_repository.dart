import '../entities/client.dart';

abstract class ClientRepository {
  Future<List<Client>> fetchClients({String query = ''});
  Future<void> createClient(Client client);
  Future<void> updateClient(Client client);
  Future<void> deleteClient(String id);

  /// Impor massal baris client. Tiap baris: `companyName`, `name`, serta
  /// opsional `email`, `phone`, `address`. Mengembalikan jumlah baris diimpor.
  Future<int> importClients(List<Map<String, dynamic>> items);
}
