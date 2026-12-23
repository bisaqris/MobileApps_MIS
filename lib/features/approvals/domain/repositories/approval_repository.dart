import 'package:mis_app/features/approvals/domain/entities/approval_item.dart';
import 'package:mis_app/features/approvals/domain/entities/cost_review.dart';

abstract interface class ApprovalRepository {
  Future<List<ApprovalItem>> fetchApprovals({
    String query = '',
    ApprovalStatus? status,
  });

  Future<ApprovalItem> getApprovalById(String id);
  Future<void> approveCost(String id, {String? note});
  Future<void> rejectCost(String id, String note);
  Future<CostReview> fetchReview(String id);
}
