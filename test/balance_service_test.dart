import 'package:flutter_test/flutter_test.dart';
import 'package:sagot_mo_muna_pre/data/models.dart';
import 'package:sagot_mo_muna_pre/services/balance_service.dart';

void main() {
  group('BalanceService', () {
    test('simplifies a three-person chain', () {
      final transfers = BalanceService.simplify({
        'a': -300,
        'b': 0,
        'c': 300,
      });

      expect(transfers, hasLength(1));
      expect(transfers.first.fromId, 'a');
      expect(transfers.first.toId, 'c');
      expect(transfers.first.amount, 300);
    });

    test('computes net balances after a partial payment', () {
      final now = DateTime.now();
      final iou = IOU(
        id: 'iou-1',
        payerId: 'me',
        participantIds: const ['friend'],
        note: 'Lights blue',
        amount: 450,
        splitType: SplitType.equal,
        splits: const {'friend': 450},
        createdAt: now,
      );
      final payment = Payment(
        id: 'pay-1',
        iouId: 'iou-1',
        fromId: 'friend',
        toId: 'me',
        forUserId: 'friend',
        amount: 150,
        paidAt: now,
        receiptNo: 'SK-C001',
      );

      final net = BalanceService.netBalances(
        ious: [iou],
        payments: [payment],
        memberIds: ['me', 'friend'],
      );

      expect(net['me'], 300);
      expect(net['friend'], -300);
    });

    test('does not count the payer own split as an amount owed', () {
      final iou = IOU(
        id: 'iou-self-split',
        payerId: 'me',
        participantIds: const ['me', 'friend'],
        note: 'Shared lunch',
        amount: 90,
        splitType: SplitType.equal,
        splits: const {'me': 30, 'friend': 60},
        createdAt: DateTime.now(),
      );

      expect(
        BalanceService.totalRemaining(iou: iou, payments: const []),
        60,
      );
    });
  });
}
