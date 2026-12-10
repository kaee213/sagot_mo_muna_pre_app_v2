import '../data/models.dart';

class BalanceService {
  static bool _counts({
    required Payment payment,
    required IOU iou,
    required String participantId,
  }) {
    if (payment.iouId != iou.id) return false;
    if ((payment.forUserId ?? payment.fromId) != participantId) return false;
    if (payment.type == PaymentType.settlement &&
        payment.offsetIouIds.contains(iou.id)) {
      return true;
    }
    return payment.toId == iou.payerId;
  }

  /// Positive = the person is owed money. Negative = the person owes money.
  static Map<String, double> netBalances({
    required List<IOU> ious,
    required List<Payment> payments,
    required List<String> memberIds,
  }) {
    final net = <String, double>{for (final id in memberIds) id: 0.0};

    for (final iou in ious) {
      if (iou.status == IOUStatus.deleted) continue;

      if (!net.containsKey(iou.payerId)) continue;
      for (final participantId in iou.participantIds) {
        if (participantId == iou.payerId) continue;
        if (!net.containsKey(participantId)) continue;
        final share = iou.splits[participantId] ?? 0.0;
        final paid = payments
            .where(
              (payment) => _counts(
                payment: payment,
                iou: iou,
                participantId: participantId,
              ),
            )
            .fold(0.0, (sum, payment) => sum + payment.amount);
        final remaining = (share - paid) > 0 ? (share - paid) : 0.0;
        if (remaining == 0) continue;

        net[iou.payerId] = (net[iou.payerId] ?? 0) + remaining;
        net[participantId] = (net[participantId] ?? 0) - remaining;
      }
    }

    return net;
  }

  static double remainingFor({
    required IOU iou,
    required String userId,
    required List<Payment> payments,
  }) {
    final share = iou.splits[userId] ?? 0.0;
    final paid = payments
        .where(
          (payment) =>
              _counts(payment: payment, iou: iou, participantId: userId),
        )
        .fold(0.0, (sum, payment) => sum + payment.amount);
    final remaining = share - paid;
    return remaining > 0 ? remaining : 0.0;
  }

  static double paidFor({
    required IOU iou,
    required String userId,
    required List<Payment> payments,
  }) {
    return payments
        .where(
          (payment) =>
              _counts(payment: payment, iou: iou, participantId: userId),
        )
        .fold(0.0, (sum, payment) => sum + payment.amount);
  }

  static double totalRemaining({
    required IOU iou,
    required List<Payment> payments,
  }) {
    return iou.participantIds.where((userId) => userId != iou.payerId).fold(
      0.0,
      (sum, userId) {
        return sum + remainingFor(iou: iou, userId: userId, payments: payments);
      },
    );
  }

  /// Greedy min-cash-flow settlement. Produces at most n-1 transfers.
  static List<Transfer> simplify(Map<String, double> netBalances) {
    final debtors =
        netBalances.entries
            .where((entry) => entry.value < -0.005)
            .map((entry) => MapEntry(entry.key, -entry.value))
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    final creditors =
        netBalances.entries
            .where((entry) => entry.value > 0.005)
            .map((entry) => MapEntry(entry.key, entry.value))
            .toList()
          ..sort((a, b) => b.value.compareTo(a.value));

    final transfers = <Transfer>[];
    var i = 0;
    var j = 0;

    while (i < debtors.length && j < creditors.length) {
      final amount = debtors[i].value < creditors[j].value
          ? debtors[i].value
          : creditors[j].value;
      if (amount > 0.005) {
        transfers.add(
          Transfer(
            fromId: debtors[i].key,
            toId: creditors[j].key,
            amount: double.parse(amount.toStringAsFixed(2)),
          ),
        );
      }
      debtors[i] = MapEntry(debtors[i].key, debtors[i].value - amount);
      creditors[j] = MapEntry(creditors[j].key, creditors[j].value - amount);
      if (debtors[i].value <= 0.005) i++;
      if (creditors[j].value <= 0.005) j++;
    }

    return transfers;
  }
}
