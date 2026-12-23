import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mis_app/core/network/dio_client.dart';
import 'package:mis_app/features/approvals/data/repositories/http_approval_repository.dart';
import 'package:mis_app/features/approvals/data/repositories/mock_approval_repository.dart';
import 'package:mis_app/features/approvals/domain/entities/approval_item.dart';
import 'package:mis_app/features/approvals/domain/entities/cost_review.dart';
import 'package:mis_app/features/approvals/domain/repositories/approval_repository.dart';

const bool _useMockData = false;

final approvalRepositoryProvider = Provider<ApprovalRepository>((ref) {
  if (_useMockData) {
    return MockApprovalRepository();
  }
  final dio = ref.watch(dioProvider);
  return HttpApprovalRepository(dio: dio);
});

final approvalSearchProvider = StateProvider<String>((ref) => '');

final approvalStatusFilterProvider =
    StateProvider<ApprovalStatus?>((ref) => null);

final approvalsProvider = FutureProvider.autoDispose<List<ApprovalItem>>((ref) {
  final query = ref.watch(approvalSearchProvider);
  final status = ref.watch(approvalStatusFilterProvider);
  return ref
      .watch(approvalRepositoryProvider)
      .fetchApprovals(query: query, status: status);
});

final costReviewProvider =
    FutureProvider.autoDispose.family<CostReview, String>((ref, id) {
  return ref.watch(approvalRepositoryProvider).fetchReview(id);
});

final approvalControllerProvider =
    StateNotifierProvider<ApprovalController, AsyncValue<void>>((ref) {
  return ApprovalController(ref);
});

class ApprovalController extends StateNotifier<AsyncValue<void>> {
  ApprovalController(this._ref) : super(const AsyncValue.data(null));

  final Ref _ref;

  String get errorMessage {
    final err = state.error;
    if (err == null) return 'Terjadi kesalahan.';
    return err.toString().replaceFirst('Exception: ', '');
  }

  Future<bool> approveCost(String id, {String? note}) async {
    state = const AsyncValue.loading();
    try {
      await _ref
          .read(approvalRepositoryProvider)
          .approveCost(id, note: note);
      state = const AsyncValue.data(null);
      _ref.invalidate(approvalsProvider);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }

  Future<bool> rejectCost(String id, String note) async {
    state = const AsyncValue.loading();
    try {
      await _ref.read(approvalRepositoryProvider).rejectCost(id, note);
      state = const AsyncValue.data(null);
      _ref.invalidate(approvalsProvider);
      return true;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return false;
    }
  }
}
