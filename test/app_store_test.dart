import 'package:flutter_test/flutter_test.dart';
import 'package:sagot_mo_muna_pre/data/models.dart';
import 'package:sagot_mo_muna_pre/state/app_store.dart';

Future<AppStore> _signedInStore() async {
  final store = AppStore();
  await store.signInWithGoogle();
  store.completeOnboarding('Ced Test', 'cedtest');
  return store;
}

void main() {
  test('records partial payments and rejects overpayment', () async {
    final store = await _signedInStore();

    final id = store.createIOU(
      note: 'Jeep fare + lunch',
      amount: 100,
      payerId: 'me',
      participantIds: const ['gethan'],
      splitType: SplitType.equal,
      splits: const {'gethan': 100},
    );

    expect(store.totalRemainingForIOU(id), 100);

    store.recordPayment(
      iouId: id,
      fromId: 'gethan',
      forUserId: 'gethan',
      amount: 40,
      note: 'Ayan na pre',
    );

    expect(store.totalRemainingForIOU(id), 60);
    expect(
      () => store.recordPayment(
        iouId: id,
        fromId: 'gethan',
        forUserId: 'gethan',
        amount: 70,
      ),
      throwsStateError,
    );
  });

  test('simplified plan writes settlement records even without a direct IOU',
      () async {
    final store = await _signedInStore();
    const circleId = 'circle-weekend';

    // Clear the seeded balances first so only the chain below remains.
    store.applySimplifiedPlan(circleId: circleId);
    final settlementsBefore = store.payments
        .where((payment) => payment.type == PaymentType.settlement)
        .length;

    // Jared owes Gethan, Gethan owes Ced. The simplified plan pays Ced
    // directly from Jared even though there is no Jared -> Ced IOU.
    store.createIOU(
      note: 'Gethan paid Jared lunch',
      amount: 50,
      payerId: 'gethan',
      participantIds: const ['jared'],
      splitType: SplitType.equal,
      splits: const {'jared': 50},
      circleId: circleId,
    );
    store.createIOU(
      note: 'Ced paid Isang kaha',
      amount: 50,
      payerId: 'me',
      participantIds: const ['gethan'],
      splitType: SplitType.equal,
      splits: const {'gethan': 50},
      circleId: circleId,
    );

    final transfers = store.simplifiedTransfers(circleId: circleId);
    expect(transfers, hasLength(1));
    expect(transfers.first.fromId, 'jared');
    expect(transfers.first.toId, 'me');

    store.applySimplifiedPlan(circleId: circleId);

    final settlements = store.payments
        .where((payment) => payment.type == PaymentType.settlement)
        .skip(settlementsBefore)
        .toList();

    expect(settlements, hasLength(1));
    expect(settlements.first.note, 'Simplified settlement');
    expect(settlements.first.offsetIouIds, isNotEmpty);
    expect(store.planApplied, isTrue);
    expect(store.simplifiedTransfers(circleId: circleId), isEmpty);
  });
}
