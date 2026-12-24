import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mis_app/features/payments/domain/entities/payment.dart';
import 'package:mis_app/features/production-costs/domain/entities/production_cost.dart';
import 'package:mis_app/features/quotations/data/repositories/http_quotation_repository.dart';

void main() {
  group('ProductionCost payload — Poin #2 (projectId UUID)', () {
    final cost = const ProductionCost(
      id: 'c1',
      projectId: '11111111-1111-1111-1111-111111111111',
      category: 'Material',
      unitPrice: 100000,
      quantity: 2,
    );

    test(
        'toJson (create) memasukkan projectId — backend CreateProductionCostDto wajib UUID',
        () {
      final json = cost.toJson();
      expect(json['projectId'], '11111111-1111-1111-1111-111111111111');
      expect(json['category'], 'Material');
      expect(json['unitPrice'], 100000);
      expect(json['quantity'], 2);
    });

    test(
        'toUpdateJson (update) TIDAK memakai projectId — UpdateProductionCostDto tidak memakainya',
        () {
      final json = cost.toUpdateJson();
      expect(json.containsKey('projectId'), isFalse);
      expect(json['category'], 'Material');
    });
  });

  group('Payment parsing — Poin #9 (anti NoSuchMethod/FormatException)', () {
    test('amount sebagai string (Decimal dari backend) tetap parse ke double',
        () {
      final p = Payment.fromJson(const {
        'id': 'p1',
        'projectId': 'proj1',
        'amount': '1500000.00',
      });
      expect(p.amount, 1500000.0);
    });

    test('amount tipe tak dikenal tidak memicu NoSuchMethodError (nilai 0)',
        () {
      final p = Payment.fromJson(const {
        'id': 'p1',
        'projectId': 'proj1',
        'amount': {'unexpected': true},
      });
      expect(p.amount, 0);
    });

    test('PaymentSummary menangani Decimal string / null dengan aman', () {
      final s = PaymentSummary.fromJson(const {
        'contractValue': '10000000',
        'totalPaid': '2500000',
        'restOfBill': '7500000',
      });
      expect(s.contractValue, 10000000.0);
      expect(s.totalPaid, 2500000.0);
      expect(s.restOfBill, 7500000.0);

      final sNull = PaymentSummary.fromJson(const {});
      expect(sNull.contractValue, 0);
      expect(sNull.totalPaid, 0);
      expect(sNull.restOfBill, 0);
    });
  });

  group('Quotation list pagination — Poin #4 (page/limit, bukan skip/take)',
      () {
    test(
        'HttpQuotationRepository.listQuotations mengirim page/limit dan TIDAK mengirim skip/take',
        () async {
      final dio = Dio();
      Map<String, dynamic>? captured;
      dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        captured = options.queryParameters;
        handler.resolve(Response(
          data: {
            'data': <dynamic>[],
            'meta': {'total': 0}
          },
          statusCode: 200,
          requestOptions: options,
        ));
      }));

      final repo = HttpQuotationRepository(dio: dio);
      final result = await repo.listQuotations(page: 1, limit: 100);

      expect(captured?['page'], 1);
      expect(captured?['limit'], 100);
      expect(captured?.containsKey('skip'), isFalse);
      expect(captured?.containsKey('take'), isFalse);
      expect(result.data, isEmpty);
      expect(result.total, 0);
    });
  });
}
