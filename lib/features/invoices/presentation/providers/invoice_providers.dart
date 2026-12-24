import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../auth/domain/entities/user.dart';
import '../../data/repositories/http_invoice_repository.dart';
import '../../domain/entities/invoice.dart';
import '../../domain/repositories/invoice_repository.dart';

final invoiceRepositoryProvider = Provider<InvoiceRepository>((ref) {
  return HttpInvoiceRepository(dio: ref.watch(dioProvider));
});

final invoiceSearchProvider = StateProvider<String>((ref) => '');
final invoiceStatusFilterProvider = StateProvider<String?>((ref) => null);
final invoiceProjectFilterProvider = StateProvider<String?>((ref) => null);

final invoicesProvider = FutureProvider.autoDispose
    .family<({List<Invoice> data, int total}), void>((ref, _) async {
  final repo = ref.watch(invoiceRepositoryProvider);
  final status = ref.watch(invoiceStatusFilterProvider);
  final projectId = ref.watch(invoiceProjectFilterProvider);
  final search = ref.watch(invoiceSearchProvider);
  return repo.listInvoices(
    status: status,
    projectId: projectId,
    search: search,
    page: 1,
    limit: 100,
  );
});

final invoicesByProjectProvider = FutureProvider.autoDispose
    .family<List<Invoice>, String>((ref, projectId) async {
  final repo = ref.watch(invoiceRepositoryProvider);
  return repo.listInvoicesByProject(projectId);
});

final invoiceProvider =
    FutureProvider.autoDispose.family<Invoice, String>((ref, id) async {
  final repo = ref.watch(invoiceRepositoryProvider);
  return repo.getInvoice(id);
});

final invoicePreviewProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, id) async {
  final repo = ref.watch(invoiceRepositoryProvider);
  return repo.getPreview(id);
});

class InvoiceController extends StateNotifier<AsyncValue<void>> {
  InvoiceController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  void _invalidate() {
    _ref.invalidate(invoicesProvider);
  }

  Future<bool> createInvoice({
    required String projectId,
    required String invoiceNumber,
    String? quotationId,
    String? dueDate,
    String? paymentInstruction,
    String? notes,
    List<Map<String, dynamic>> items = const [],
    int discountAmount = 0,
    int taxPercent = 0,
    int taxAmount = 0,
    int downPayment = 0,
    String? paymentTermLabel,
    List<String> termsOfCondition = const [],
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(invoiceRepositoryProvider).createInvoice({
        'projectId': projectId,
        if (quotationId != null && quotationId.isNotEmpty)
          'quotationId': quotationId,
        'invoiceNumber': invoiceNumber.trim(),
        if (dueDate != null && dueDate.isNotEmpty) 'dueDate': dueDate,
        if (paymentInstruction != null && paymentInstruction.isNotEmpty)
          'paymentInstruction': paymentInstruction,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (discountAmount > 0) 'discountAmount': discountAmount,
        if (taxPercent > 0) 'taxPercent': taxPercent,
        if (taxAmount > 0) 'taxAmount': taxAmount,
        if (downPayment > 0) 'downPayment': downPayment,
        if (paymentTermLabel != null && paymentTermLabel.isNotEmpty)
          'paymentTermLabel': paymentTermLabel,
        if (termsOfCondition.isNotEmpty) 'termsOfCondition': termsOfCondition,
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

  Future<bool> updateInvoice(String id, Map<String, dynamic> payload) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(invoiceRepositoryProvider).updateInvoice(id, payload);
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
      await _ref.read(invoiceRepositoryProvider).updateInvoiceStatus(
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

final invoiceControllerProvider =
    StateNotifierProvider<InvoiceController, AsyncValue<void>>((ref) {
  return InvoiceController(ref);
});

/// FINANCE / DIREKTUR boleh membuat dan mengedit invoice.
bool canWriteInvoice(UserRole? role) =>
    role != null && {UserRole.director, UserRole.finance}.contains(role);

/// Hanya DIREKTUR boleh approve/reject; FINANCE/DIREKTUR bisa PAID/OVERDUE.
bool canDecideInvoiceStatus(UserRole? role, String status) {
  if (role == null) return false;
  final upper = status.toUpperCase();
  if (upper == 'APPROVED' || upper == 'REJECTED') {
    return role == UserRole.director;
  }
  if (upper == 'PAID' || upper == 'OVERDUE') {
    return role == UserRole.director || role == UserRole.finance;
  }
  return false;
}
