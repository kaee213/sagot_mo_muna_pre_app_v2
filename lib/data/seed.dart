import 'models.dart';

class SeedData {
  static const String me = 'me';
  static const String gethan = 'gethan';
  static const String jared = 'jared';
  static const String simon = 'simon';
  static const String deks = 'deks';
  static const String nico = 'nico';
  static const String jm = 'jm';

  static DateTime day(int offset, [int hour = 19]) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + offset, hour, 0);
  }

  static final List<AppUser> users = [
    const AppUser(
      id: me,
      name: 'Ced',
      username: '@ced',
      avatarColor: 0xFF184830,
      isCurrentUser: true,
    ),
    const AppUser(
      id: gethan,
      name: 'Gethan',
      username: '@gethan',
      avatarColor: 0xFFD8F0A8,
    ),
    const AppUser(
      id: jared,
      name: 'Jared',
      username: '@jared',
      avatarColor: 0xFF90A890,
    ),
    const AppUser(
      id: simon,
      name: 'Simon',
      username: '@simon',
      avatarColor: 0xFF9DA9A1,
    ),
    const AppUser(
      id: deks,
      name: 'Deks',
      username: '@deks',
      avatarColor: 0xFFB47A18,
    ),
    const AppUser(
      id: nico,
      name: 'Nico',
      username: '@nico',
      avatarColor: 0xFF7B9C86,
    ),
    const AppUser(
      id: jm,
      name: 'JM',
      username: '@jm',
      avatarColor: 0xFFB4472F,
    ),
  ];

  static List<IOU> buildIOUS() {
    return [
      IOU(
        id: 'iou-lights-blue',
        payerId: me,
        participantIds: const [gethan],
        note: 'Lights blue',
        amount: 450,
        splitType: SplitType.equal,
        splits: const {gethan: 450},
        createdAt: day(-9),
        dueDate: day(-4),
        remindersEnabled: true,
      ),
      IOU(
        id: 'iou-jm-birthday',
        payerId: me,
        participantIds: const [simon, gethan],
        note: 'Grab papunta birthday ni JM sa monday',
        amount: 600,
        splitType: SplitType.equal,
        splits: const {simon: 300, gethan: 300},
        createdAt: day(-7),
        dueDate: day(3),
        remindersEnabled: true,
        circleId: 'circle-friday',
      ),
      IOU(
        id: 'iou-jared-lunch',
        payerId: me,
        participantIds: const [jared],
        note: 'Jeep fare + lunch',
        amount: 350,
        splitType: SplitType.equal,
        splits: const {jared: 350},
        createdAt: day(-4),
        dueDate: day(4),
        remindersEnabled: true,
      ),
      IOU(
        id: 'iou-isang-kaha',
        payerId: me,
        participantIds: const [gethan],
        note: 'Isang kaha',
        amount: 450,
        splitType: SplitType.equal,
        splits: const {gethan: 450},
        createdAt: day(-20),
        dueDate: day(-10),
        remindersEnabled: true,
        status: IOUStatus.settled,
      ),
      IOU(
        id: 'iou-friday-lunch',
        payerId: jared,
        participantIds: const [me],
        note: 'Friday lunch',
        amount: 150,
        splitType: SplitType.equal,
        splits: const {me: 150},
        createdAt: day(-12),
        dueDate: day(-6),
        remindersEnabled: true,
      ),
    ];
  }

  static List<Payment> buildPayments() {
    return [
      Payment(
        id: 'pay-lights-blue-1',
        iouId: 'iou-lights-blue',
        fromId: gethan,
        toId: me,
        forUserId: gethan,
        amount: 150,
        paidAt: day(-6),
        note: 'Ayan na pre',
        receiptNo: 'SK-C217',
      ),
      Payment(
        id: 'pay-isang-kaha-1',
        iouId: 'iou-isang-kaha',
        fromId: gethan,
        toId: me,
        forUserId: gethan,
        amount: 150,
        paidAt: day(-15),
        note: 'Piso-piso muna',
        receiptNo: 'SK-C218',
      ),
      Payment(
        id: 'pay-isang-kaha-2',
        iouId: 'iou-isang-kaha',
        fromId: gethan,
        toId: me,
        forUserId: gethan,
        amount: 300,
        paidAt: day(-11),
        note: 'Lunod na, bayad na',
        receiptNo: 'SK-C219',
      ),
    ];
  }

  static List<CircleModel> buildCircles() {
    return [
      CircleModel(
        id: 'circle-friday',
        name: 'Friday barkada friends',
        icon: '🍻',
        memberIds: const [me, gethan, jared, simon, deks],
        createdAt: day(-30, 12),
      ),
      CircleModel(
        id: 'circle-weekend',
        name: 'Weekend barkada',
        icon: '🏕️',
        memberIds: const [me, gethan, jared],
        createdAt: day(-14, 12),
      ),
    ];
  }

  static List<FriendRequest> buildRequests() {
    return [
      FriendRequest(
        id: 'req-nico',
        fromId: me,
        toUsername: '@nico',
        status: 'sent',
        createdAt: day(-1, 16),
      ),
    ];
  }

  static List<ActivityItem> buildActivity() {
    return [
      ActivityItem(
        id: 'act-1',
        type: ActivityType.paymentRecorded,
        title: 'Gethan paid ₱150.00',
        detail: 'Lights blue · Ayan na pre',
        createdAt: day(-6),
        iouId: 'iou-lights-blue',
        paymentId: 'pay-lights-blue-1',
        actorId: gethan,
      ),
      ActivityItem(
        id: 'act-2',
        type: ActivityType.iouCreated,
        title: 'IOU added · ₱350.00',
        detail: 'Jeep fare + lunch with Jared',
        createdAt: day(-4),
        iouId: 'iou-jared-lunch',
        actorId: me,
      ),
      ActivityItem(
        id: 'act-3',
        type: ActivityType.paymentRecorded,
        title: 'Gethan paid ₱300.00',
        detail: 'Isang kaha · Lunod na, bayad na',
        createdAt: day(-11),
        iouId: 'iou-isang-kaha',
        paymentId: 'pay-isang-kaha-2',
        actorId: gethan,
      ),
      ActivityItem(
        id: 'act-4',
        type: ActivityType.iouCreated,
        title: 'IOU added · ₱600.00',
        detail: 'Grab papunta birthday ni JM sa monday',
        createdAt: day(-7),
        iouId: 'iou-jm-birthday',
        actorId: me,
      ),
    ];
  }
}
