enum SplitType { equal, custom }

extension SplitTypeX on SplitType {
  String get label => this == SplitType.equal ? 'Equal split' : 'Custom split';
}

enum IOUStatus { open, settled, settledBySimplification, deleted }

extension IOUStatusX on IOUStatus {
  String get label {
    switch (this) {
      case IOUStatus.open:
        return 'Open';
      case IOUStatus.settled:
        return 'Settled';
      case IOUStatus.settledBySimplification:
        return 'Settled by simplification';
      case IOUStatus.deleted:
        return 'Deleted';
    }
  }
}

enum PaymentType { payment, settlement }

extension PaymentTypeX on PaymentType {
  String get label => this == PaymentType.payment ? 'Payment' : 'Settlement';
}

enum ActivityType {
  iouCreated,
  paymentRecorded,
  settlementApplied,
  iouEdited,
  iouDeleted,
  friendRequestSent,
  circleCreated,
}

class AppUser {
  final String id;
  final String name;
  final String username;
  final int avatarColor;
  final bool isCurrentUser;

  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.avatarColor,
    this.isCurrentUser = false,
  });

  AppUser copyWith({
    String? id,
    String? name,
    String? username,
    int? avatarColor,
    bool? isCurrentUser,
  }) {
    return AppUser(
      id: id ?? this.id,
      name: name ?? this.name,
      username: username ?? this.username,
      avatarColor: avatarColor ?? this.avatarColor,
      isCurrentUser: isCurrentUser ?? this.isCurrentUser,
    );
  }
}

class IOU {
  final String id;
  final String payerId;
  final List<String> participantIds;
  final String note;
  final double amount;
  final SplitType splitType;
  final Map<String, double> splits;
  final DateTime createdAt;
  final DateTime? dueDate;
  final bool remindersEnabled;
  final IOUStatus status;
  final String? circleId;

  const IOU({
    required this.id,
    required this.payerId,
    required this.participantIds,
    required this.note,
    required this.amount,
    required this.splitType,
    required this.splits,
    required this.createdAt,
    this.dueDate,
    this.remindersEnabled = true,
    this.status = IOUStatus.open,
    this.circleId,
  });

  bool get isDeleted => status == IOUStatus.deleted;

  bool get isOpen => status == IOUStatus.open;

  bool get isOverdue {
    final due = dueDate;
    return isOpen && due != null && due.isBefore(DateTime.now());
  }

  IOU copyWith({
    String? id,
    String? payerId,
    List<String>? participantIds,
    String? note,
    double? amount,
    SplitType? splitType,
    Map<String, double>? splits,
    DateTime? createdAt,
    DateTime? dueDate,
    bool? clearDueDate,
    bool? remindersEnabled,
    IOUStatus? status,
    String? circleId,
  }) {
    return IOU(
      id: id ?? this.id,
      payerId: payerId ?? this.payerId,
      participantIds: participantIds ?? this.participantIds,
      note: note ?? this.note,
      amount: amount ?? this.amount,
      splitType: splitType ?? this.splitType,
      splits: splits ?? this.splits,
      createdAt: createdAt ?? this.createdAt,
      dueDate: clearDueDate == true ? null : (dueDate ?? this.dueDate),
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      status: status ?? this.status,
      circleId: circleId ?? this.circleId,
    );
  }
}

class Payment {
  final String id;
  final String iouId;
  final String fromId;
  final String toId;
  final String? forUserId;
  final double amount;
  final DateTime paidAt;
  final String? note;
  final PaymentType type;
  final String receiptNo;
  final List<String> offsetIouIds;

  const Payment({
    required this.id,
    required this.iouId,
    required this.fromId,
    required this.toId,
    this.forUserId,
    required this.amount,
    required this.paidAt,
    this.note,
    this.type = PaymentType.payment,
    required this.receiptNo,
    this.offsetIouIds = const [],
  });

}

class CircleModel {
  final String id;
  final String name;
  final String icon;
  final List<String> memberIds;
  final DateTime createdAt;

  const CircleModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.memberIds,
    required this.createdAt,
  });
}

class FriendRequest {
  final String id;
  final String fromId;
  final String toUsername;
  final String status;
  final DateTime createdAt;

  const FriendRequest({
    required this.id,
    required this.fromId,
    required this.toUsername,
    required this.status,
    required this.createdAt,
  });
}

class ActivityItem {
  final String id;
  final ActivityType type;
  final String title;
  final String detail;
  final DateTime createdAt;
  final String? iouId;
  final String? paymentId;
  final String? actorId;

  const ActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.detail,
    required this.createdAt,
    this.iouId,
    this.paymentId,
    this.actorId,
  });
}

class ReminderSettings {
  final bool enabled;
  final List<int> intervals;
  final int hour;
  final int minute;
  final String timezone;

  const ReminderSettings({
    this.enabled = true,
    this.intervals = const [0, 1, 3, 7],
    this.hour = 9,
    this.minute = 0,
    this.timezone = 'Asia/Manila',
  });

  ReminderSettings copyWith({
    bool? enabled,
    List<int>? intervals,
    int? hour,
    int? minute,
    String? timezone,
  }) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      intervals: intervals ?? this.intervals,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      timezone: timezone ?? this.timezone,
    );
  }
}

class Transfer {
  final String fromId;
  final String toId;
  final double amount;
  final List<String> offsetIouIds;

  const Transfer({
    required this.fromId,
    required this.toId,
    required this.amount,
    this.offsetIouIds = const [],
  });

  Transfer copyWith({
    String? fromId,
    String? toId,
    double? amount,
    List<String>? offsetIouIds,
  }) {
    return Transfer(
      fromId: fromId ?? this.fromId,
      toId: toId ?? this.toId,
      amount: amount ?? this.amount,
      offsetIouIds: offsetIouIds ?? this.offsetIouIds,
    );
  }
}
