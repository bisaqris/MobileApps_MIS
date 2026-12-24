import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../auth/domain/entities/user.dart';
import '../../data/repositories/http_payment_repository.dart';
import '../../domain/entities/payment.dart';
import '../../domain/repositories/payment_repository.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  return HttpPaymentRepository(dio: ref.watch(dioProvider));
});

final paymentsByProjectProvider =
    FutureProvider.autoDispose.family<List<Payment>, String>((ref, projectId) async {
  final repo = ref.watch(paymentRepositoryProvider);
  return repo.listPayments(projectId);
});

final paymentSummaryProvider =
    FutureProvider.autoDispose.family<PaymentSummary, String>((ref, projectId) async {
  final repo = ref.watch(paymentRepositoryProvider);
  return repo.getPaymentSummary(projectId);
});

class PaymentController extends StateNotifier<AsyncValue<void>> {
  PaymentController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  void _invalidate(String projectId) {
    _ref.invalidate(paymentsByProjectProvider(projectId));
    _ref.invalidate(paymentSummaryProvider(projectId));
  }

  Future<bool> createPayment(String projectId, {
    required double amount,
    String? paymentMethod,
    String? bankTo,
    String? bankAccount,
    String? note,
    String? paidAt,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(paymentRepositoryProvider).createPayment(projectId, {
        'amount': amount,
        if (paymentMethod != null && paymentMethod.isNotEmpty)
          'paymentMethod': paymentMethod,
        if (bankTo != null && bankTo.isNotEmpty) 'bankTo': bankTo,
        if (bankAccount != null && bankAccount.isNotEmpty)
          'bankAccount': bankAccount,
        if (note != null && note.isNotEmpty) 'note': note,
        if (paidAt != null && paidAt.isNotEmpty) 'paidAt': paidAt,
      });
      _invalidate(projectId);
      state = const AsyncValue.data(null);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}

final paymentControllerProvider =
    StateNotifierProvider<PaymentController, AsyncValue<void>>((ref) {
  return PaymentController(ref);
});

/// SALES / FINANCE / DIREKTUR boleh mencatat pembayaran.
bool canRecordPayment(UserRole? role) =>
    role != null && {UserRole.director, UserRole.finance, UserRole.sales}.contains(role);
