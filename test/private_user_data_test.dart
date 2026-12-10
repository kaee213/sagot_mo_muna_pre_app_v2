import 'package:flutter_test/flutter_test.dart';
import 'package:sagot_mo_muna_pre/data/private_user_data.dart';
import 'package:sagot_mo_muna_pre/data/seed.dart';
import 'package:sagot_mo_muna_pre/data/models.dart';

void main() {
  test('private account data survives a Firestore map round trip', () {
    final original = PrivateUserData(
      users: SeedData.users,
      ious: SeedData.buildIOUS(),
      payments: SeedData.buildPayments(),
      circles: SeedData.buildCircles(),
      requests: SeedData.buildRequests(),
      activity: SeedData.buildActivity(),
      reminders: const ReminderSettings(
        enabled: false,
        intervals: [0, 3, 7],
        hour: 10,
        minute: 30,
        timezone: 'Asia/Manila',
      ),
    );

    final restored = PrivateUserData.fromJson(original.toJson());

    expect(
      restored.users.map((user) => user.id),
      original.users.map((u) => u.id),
    );
    expect(
      restored.ious.map((iou) => iou.id),
      original.ious.map((iou) => iou.id),
    );
    expect(
      restored.payments.map((payment) => payment.id),
      original.payments.map((payment) => payment.id),
    );
    expect(
      restored.circles.map((circle) => circle.id),
      original.circles.map((circle) => circle.id),
    );
    expect(
      restored.requests.map((request) => request.id),
      original.requests.map((request) => request.id),
    );
    expect(
      restored.activity.map((item) => item.id),
      original.activity.map((item) => item.id),
    );
    expect(restored.ious.first.dueDate, original.ious.first.dueDate);
    expect(restored.payments.first.amount, original.payments.first.amount);
    expect(restored.reminders.enabled, isFalse);
    expect(restored.reminders.intervals, [0, 3, 7]);
    expect(restored.reminders.hour, 10);
    expect(restored.reminders.minute, 30);
  });
}
