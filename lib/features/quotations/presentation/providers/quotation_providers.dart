import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../auth/domain/entities/user.dart';
import '../../data/repositories/http_quotation_repository.dart';
import '../../domain/entities/quotation.dart';
import '../../domain/repositories/quotation_repository.dart';

final quotationRepositoryProvider = Provider<QuotationRepository>((ref) {
  return HttpQuotationRepository(dio: ref.watch(dioProvider));
});

/// Kueri untuk daftar quotation lintas proyek.
final quotationSearchProvider = StateProvider<String>((ref) => '');
final quotationStatusFilterProvider = StateProvider<String?>((ref) => null);
final quotationProjectFilterProvider = StateProvider<String?>((ref) => null);

/// Daftar quotation lintas proyek (hanya SALES/FINANCE/DIREKTUR boleh baca).
final quotationsProvider = FutureProvider.autoDispose
    .family<({List<Quotation> data, int total}), void>((ref, _) async {
  final repo = ref.watch(quotationRepositoryProvider);
  final status = ref.watch(quotationStatusFilterProvider);
  final projectId = ref.watch(quotationProjectFilterProvider);
  final search = ref.watch(quotationSearchProvider);
  return repo.listQuotations(
    status: status,
    projectId: projectId,
    search: search,
    page: 1,
    limit: 100,
  );
});

/// Daftar quotation milik satu proyek (pakai tab di project detail).
final quotationsByProjectProvider = FutureProvider.autoDispose
    .family<List<Quotation>, String>((ref, projectId) async {
  final repo = ref.watch(quotationRepositoryProvider);
  return repo.listQuotationsByProject(projectId);
});

/// Detail satu quotation.
final quotationProvider =
    FutureProvider.autoDispose.family<Quotation, String>((ref, id) async {
  final repo = ref.watch(quotationRepositoryProvider);
  return repo.getQuotation(id);
});

/// Preview lengkap dokumen quotation (termasuk klien & perusahaan).
final quotationPreviewProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) async {
  final repo = ref.watch(quotationRepositoryProvider);
  return repo.getPreview(id);
});

class QuotationController extends StateNotifier<AsyncValue<void>> {
  QuotationController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  void _invalidate() {
    _ref.invalidate(quotationsProvider);
  }

  Future<bool> createQuotation({
    required String projectId,
    required String quotationNumber,
    List<Map<String, dynamic>> items = const [],
    int discountPercent = 0,
    int discountAmount = 0,
    int taxAmount = 0,
    String? notes,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(quotationRepositoryProvider).createQuotation({
        'projectId': projectId,
        'quotationNumber': quotationNumber.trim(),
        if (discountPercent > 0) 'discountPercent': discountPercent,
        if (discountAmount > 0) 'discountAmount': discountAmount,
        if (taxAmount > 0) 'taxAmount': taxAmount,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        'items': items,
      });
      _invalidate();
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> updateQuotation(String id, Map<String, dynamic> payload) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(quotationRepositoryProvider).updateQuotation(id, payload);
      _invalidate();
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> updateStatus(
    String id, {
    required String status,
    String? note,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(quotationRepositoryProvider).updateQuotationStatus(
            id,
            status: status,
            note: note,
          );
      _invalidate();
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final quotationControllerProvider =
    StateNotifierProvider<QuotationController, AsyncValue<void>>((ref) {
  return QuotationController(ref);
});

/// Role yang boleh membuat/mengedit quotation (selaras backend: SALES/FINANCE/DIREKTUR).
bool canWriteQuotation(UserRole? role) =>
    role != null &&
    {UserRole.director, UserRole.finance, UserRole.sales}.contains(role);

/// Role yang boleh approve/reject quotation (hanya DIREKTUR).
bool canDecideQuotation(UserRole? role) =>
    role != null && role == UserRole.director;
