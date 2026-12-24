import 'package:flutter_test/flutter_test.dart';
import 'package:mis_app/features/approvals/data/repositories/approval_model.dart';
import 'package:mis_app/features/auth/domain/entities/user.dart';
import 'package:mis_app/features/clients/data/repositories/client_model.dart';
import 'package:mis_app/features/invoices/domain/entities/invoice.dart';
import 'package:mis_app/features/production-costs/domain/entities/production_cost.dart';
import 'package:mis_app/features/quotations/domain/entities/quotation.dart';
import 'package:mis_app/features/users/domain/entities/user.dart';

void main() {
  group('Backend Decimal string parsing', () {
    test('ProductionCost.fromJson parses "50000.00" Decimal strings', () {
      final cost = ProductionCost.fromJson(const {
        'id': '11111111-1111-1111-1111-111111111111',
        'projectId': '22222222-2222-2222-2222-222222222222',
        'category': 'Fee SDM Internal',
        'unitPrice': '50000.00',
        'quantity': 2,
        'frequency': 3,
        'amount': '300000.00',
        'status': 'PENDING',
        'approvedBy': null,
      });
      expect(cost.unitPrice, 50000.0);
      expect(cost.amount, 300000.0);
      expect(cost.quantity, 2);
      expect(cost.frequency, 3);
      expect(cost.approvedByName, isNull);
    });

    test('ProductionCost.fromJson tolerates null and num values', () {
      final cost = ProductionCost.fromJson(const {
        'unitPrice': null,
        'amount': 12500.5,
        'quantity': null,
        'frequency': '2',
      });
      expect(cost.unitPrice, 0.0);
      expect(cost.amount, 12500.5);
      expect(cost.quantity, 1);
      expect(cost.frequency, 2);
    });

    test('Quotation.fromJson parses nested Decimal strings', () {
      final q = Quotation.fromJson(const {
        'id': 'q1',
        'projectId': 'p1',
        'quotationNumber': 'Q-001',
        'subtotal': '100000.00',
        'discountPercent': '10.00',
        'discountAmount': '10000.00',
        'taxAmount': '9000.00',
        'totalValue': '99000.00',
        'items': [
          {
            'item': 'Jasa',
            'unitPrice': '50000.00',
            'quantity': 2,
            'subTotal': '100000.00'
          },
        ],
      });
      expect(q.subtotal, 100000.0);
      expect(q.totalValue, 99000.0);
      expect(q.items.single.unitPrice, 50000.0);
      expect(q.items.single.subTotal, 100000.0);
    });

    test('Invoice.fromJson parses nested Decimal strings', () {
      final inv = Invoice.fromJson(const {
        'id': 'i1',
        'projectId': 'p1',
        'invoiceNumber': 'INV-001',
        'subtotal': '200000.00',
        'taxPercent': '2.00',
        'taxAmount': '4000.00',
        'amount': '204000.00',
        'downPayment': '50000.00',
        'items': [
          {
            'item': 'Jasa',
            'unitPrice': '100000.00',
            'quantity': 2,
            'subTotal': '200000.00'
          },
        ],
      });
      expect(inv.amount, 204000.0);
      expect(inv.taxPercent, 2.0);
      expect(inv.downPayment, 50000.0);
      expect(inv.items.single.unitPrice, 100000.0);
    });

    test('ApprovalModel.fromJson parses "50000.00" without crashing', () {
      final a = ApprovalModel.fromJson(const {
        'id': 'a1',
        'projectId': 'p1',
        'project': {'id': 'p1', 'name': 'Proyek A'},
        'category': 'Sewa Alat',
        'unitPrice': '50000.00',
        'quantity': 2,
        'frequency': 1,
        'amount': '100000.00',
        'status': 'PENDING',
        'createdBy': {'id': 'u1', 'name': 'Budi'},
      });
      expect(a.unitPrice, 50000);
      expect(a.amount, 100000);
      expect(a.projectName, 'Proyek A');
    });
  });

  group('Nullable bool / null API fields', () {
    test('UserAccount.fromJson from /users/production-team (no isActive key)',
        () {
      final u = UserAccount.fromJson(const {
        'id': 'u1',
        'name': 'Andi',
        'email': 'andi@makro.id',
        'role': 'PRODUKSI',
      });
      expect(u.isActive, isTrue);
      expect(u.role, UserRole.production);
    });

    test('UserAccount.fromJson tolerates explicit null isActive', () {
      final u = UserAccount.fromJson(const {
        'id': 'u1',
        'name': 'Andi',
        'email': 'andi@makro.id',
        'role': 'PRODUKSI',
        'isActive': null,
      });
      expect(u.isActive, isTrue);
    });

    test('UserAccount.fromJson reads false isActive', () {
      final u = UserAccount.fromJson(const {
        'id': 'u1',
        'name': 'Andi',
        'email': 'andi@makro.id',
        'role': 'PRODUKSI',
        'isActive': false,
      });
      expect(u.isActive, isFalse);
    });
  });

  group('Client payload UUID contract (UpsertClientDto)', () {
    const uuid = '33333333-3333-3333-3333-333333333333';

    test('ClientModel.toPayload includes valid UUID companyClientId', () {
      final payload = const ClientModel(
        id: '',
        name: 'Budi',
        email: '',
        phone: '',
        companyId: uuid,
      ).toPayload();
      expect(payload['companyClientId'], uuid);
      expect(payload['name'], 'Budi');
    });

    test('ClientModel.toPayload omits empty companyId (no invalid UUID sent)',
        () {
      final payload = const ClientModel(
        id: '',
        name: 'Budi',
        email: '',
        phone: '',
        companyId: '',
      ).toPayload();
      expect(payload.containsKey('companyClientId'), isFalse);
    });

    test('ClientModel.fromJson reads companyClientId as UUID', () {
      final c = ClientModel.fromJson(const {
        'id': 'c1',
        'name': 'Budi',
        'companyClientId': uuid,
        'company': {'id': uuid, 'name': 'PT Contoh'},
      });
      expect(c.companyId, uuid);
      expect(c.companyName, 'PT Contoh');
    });
  });
}
