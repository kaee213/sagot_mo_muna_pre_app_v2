import 'package:flutter_test/flutter_test.dart';
import 'package:sagot_mo_muna_pre/data/models.dart';
import 'package:sagot_mo_muna_pre/services/profile_store.dart';
import 'package:sagot_mo_muna_pre/state/app_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppStore> _signedInStore() async {
  final store = AppStore();
  await store.completeOnboarding('Ced Test');
  return store;
}

void main() {
  test('live store starts without seeded demo data', () {
    final store = AppStore(useSeedData: false);

    expect(store.users, isEmpty);
    expect(store.ious, isEmpty);
    expect(store.payments, isEmpty);
    expect(store.circles, isEmpty);
  });
  test('asks for a name only once and restores it on the next launch',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final firstLaunch = AppStore(profileStore: ProfileStore(prefs));
    expect(firstLaunch.isOnboarded, isFalse);

    await firstLaunch.completeOnboarding('Migo');
    expect(firstLaunch.isOnboarded, isTrue);
    expect(firstLaunch.currentUser.name, 'Migo');
    expect(firstLaunch.currentUser.username, '@migo');

    final nextLaunch = AppStore(profileStore: ProfileStore(prefs));
    expect(nextLaunch.isOnboarded, isTrue);
    expect(nextLaunch.currentUser.name, 'Migo');
  });

  test('recording a payment and rejecting overpayment', () async {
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

  test('self split is not treated as money owed back to the payer', () async {
    final store = await _signedInStore();
    final owedBefore = store.totalOwedToCurrentUser();
    final owesBefore = store.totalCurrentUserOwes();

    store.createIOU(
      note: 'Shared lunch',
      amount: 90,
      payerId: 'me',
      participantIds: const ['me', 'jared'],
      splitType: SplitType.custom,
      splits: const {'me': 30, 'jared': 60},
    );

    expect(store.totalOwedToCurrentUser(), owedBefore + 60);
    expect(store.totalCurrentUserOwes(), owesBefore);

    store.createIOU(
      note: 'Jared paid lunch',
      amount: 30,
      payerId: 'jared',
      participantIds: const ['me'],
      splitType: SplitType.equal,
      splits: const {'me': 30},
    );
    expect(store.totalCurrentUserOwes(), owesBefore + 30);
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
