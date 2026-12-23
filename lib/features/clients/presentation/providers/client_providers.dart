import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/repositories/http_client_repository.dart';
import '../../domain/entities/client.dart';
import '../../domain/repositories/client_repository.dart';

final clientRepositoryProvider = Provider<ClientRepository>((ref) {
  return HttpClientRepository(dio: ref.watch(dioProvider));
});

final clientSearchProvider = StateProvider<String>((ref) => '');

/// Seluruh client dari server (tanpa filter).
final allClientsProvider = FutureProvider.autoDispose<List<Client>>((ref) {
  return ref.watch(clientRepositoryProvider).fetchClients();
});

/// Filter pencarian dilakukan lokal karena `GET /clients` mengabaikan query
/// `search` (pencarian dilakukan di sisi aplikasi).
final clientsProvider = FutureProvider.autoDispose<List<Client>>((ref) async {
  final query = ref.watch(clientSearchProvider).trim().toLowerCase();
  final all = await ref.watch(allClientsProvider.future);
  if (query.isEmpty) return all;
  return all.where((c) {
    return c.name.toLowerCase().contains(query) ||
        (c.companyName?.toLowerCase().contains(query) ?? false) ||
        c.email.toLowerCase().contains(query) ||
        c.phone.toLowerCase().contains(query) ||
        (c.address?.toLowerCase().contains(query) ?? false);
  }).toList();
});

final clientControllerProvider =
    StateNotifierProvider<ClientController, AsyncValue<void>>((ref) {
  return ClientController(ref);
});

class ClientController extends StateNotifier<AsyncValue<void>> {
  ClientController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  void _invalidate() {
    _ref.invalidate(allClientsProvider);
    _ref.invalidate(clientsProvider);
  }

  Future<bool> createClient(Client client) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(clientRepositoryProvider).createClient(client);
      _invalidate();
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> updateClient(Client client) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(clientRepositoryProvider).updateClient(client);
      _invalidate();
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> deleteClient(String id) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(clientRepositoryProvider).deleteClient(id);
      _invalidate();
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<int> importClients(List<Map<String, dynamic>> items) async {
    state = const AsyncValue.loading();
    try {
      final imported =
          await _ref.read(clientRepositoryProvider).importClients(items);
      _invalidate();
      state = const AsyncValue.data(null);
      return imported;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return -1;
    }
  }
}
