import 'models.dart';

class PrivateUserData {
  const PrivateUserData({
    required this.users,
    required this.ious,
    required this.payments,
    required this.circles,
    required this.requests,
    required this.activity,
    required this.reminders,
  });

  final List<AppUser> users;
  final List<IOU> ious;
  final List<Payment> payments;
  final List<CircleModel> circles;
  final List<FriendRequest> requests;
  final List<ActivityItem> activity;
  final ReminderSettings reminders;

  factory PrivateUserData.fromJson(Map<String, dynamic> json) {
    if (json['version'] != 1) {
      throw const FormatException('Unsupported private data version.');
    }
    return PrivateUserData(
      users: _list(
        json,
        'users',
        (item) => AppUser(
          id: item['id'] as String,
          name: item['name'] as String,
          username: item['username'] as String,
          avatarColor: item['avatarColor'] as int,
          isCurrentUser: item['isCurrentUser'] as bool? ?? false,
        ),
      ),
      ious: _list(
        json,
        'ious',
        (item) => IOU(
          id: item['id'] as String,
          payerId: item['payerId'] as String,
          participantIds: List<String>.from(item['participantIds'] as List),
          note: item['note'] as String,
          amount: (item['amount'] as num).toDouble(),
          splitType: _enumValue(SplitType.values, item['splitType']),
          splits: (item['splits'] as Map<String, dynamic>).map(
            (key, value) => MapEntry(key, (value as num).toDouble()),
          ),
          createdAt: _date(item['createdAt']),
          dueDate: item['dueDate'] == null ? null : _date(item['dueDate']),
          remindersEnabled: item['remindersEnabled'] as bool,
          status: _enumValue(IOUStatus.values, item['status']),
          circleId: item['circleId'] as String?,
        ),
      ),
      payments: _list(
        json,
        'payments',
        (item) => Payment(
          id: item['id'] as String,
          iouId: item['iouId'] as String,
          fromId: item['fromId'] as String,
          toId: item['toId'] as String,
          forUserId: item['forUserId'] as String?,
          amount: (item['amount'] as num).toDouble(),
          paidAt: _date(item['paidAt']),
          note: item['note'] as String?,
          type: _enumValue(PaymentType.values, item['type']),
          receiptNo: item['receiptNo'] as String,
          offsetIouIds: List<String>.from(item['offsetIouIds'] as List),
        ),
      ),
      circles: _list(
        json,
        'circles',
        (item) => CircleModel(
          id: item['id'] as String,
          name: item['name'] as String,
          icon: item['icon'] as String,
          memberIds: List<String>.from(item['memberIds'] as List),
          createdAt: _date(item['createdAt']),
        ),
      ),
      requests: _list(
        json,
        'requests',
        (item) => FriendRequest(
          id: item['id'] as String,
          fromId: item['fromId'] as String,
          toUsername: item['toUsername'] as String,
          status: item['status'] as String,
          createdAt: _date(item['createdAt']),
        ),
      ),
      activity: _list(
        json,
        'activity',
        (item) => ActivityItem(
          id: item['id'] as String,
          type: _enumValue(ActivityType.values, item['type']),
          title: item['title'] as String,
          detail: item['detail'] as String,
          createdAt: _date(item['createdAt']),
          iouId: item['iouId'] as String?,
          paymentId: item['paymentId'] as String?,
          actorId: item['actorId'] as String?,
        ),
      ),
      reminders: _remindersFromJson(json['reminders'] as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() => {
    'version': 1,
    'users': users
        .map(
          (user) => {
            'id': user.id,
            'name': user.name,
            'username': user.username,
            'avatarColor': user.avatarColor,
            'isCurrentUser': user.isCurrentUser,
          },
        )
        .toList(),
    'ious': ious
        .map(
          (iou) => {
            'id': iou.id,
            'payerId': iou.payerId,
            'participantIds': iou.participantIds,
            'note': iou.note,
            'amount': iou.amount,
            'splitType': iou.splitType.name,
            'splits': iou.splits,
            'createdAt': iou.createdAt.toIso8601String(),
            'dueDate': iou.dueDate?.toIso8601String(),
            'remindersEnabled': iou.remindersEnabled,
            'status': iou.status.name,
            'circleId': iou.circleId,
          },
        )
        .toList(),
    'payments': payments
        .map(
          (payment) => {
            'id': payment.id,
            'iouId': payment.iouId,
            'fromId': payment.fromId,
            'toId': payment.toId,
            'forUserId': payment.forUserId,
            'amount': payment.amount,
            'paidAt': payment.paidAt.toIso8601String(),
            'note': payment.note,
            'type': payment.type.name,
            'receiptNo': payment.receiptNo,
            'offsetIouIds': payment.offsetIouIds,
          },
        )
        .toList(),
    'circles': circles
        .map(
          (circle) => {
            'id': circle.id,
            'name': circle.name,
            'icon': circle.icon,
            'memberIds': circle.memberIds,
            'createdAt': circle.createdAt.toIso8601String(),
          },
        )
        .toList(),
    'requests': requests
        .map(
          (request) => {
            'id': request.id,
            'fromId': request.fromId,
            'toUsername': request.toUsername,
            'status': request.status,
            'createdAt': request.createdAt.toIso8601String(),
          },
        )
        .toList(),
    'activity': activity
        .map(
          (item) => {
            'id': item.id,
            'type': item.type.name,
            'title': item.title,
            'detail': item.detail,
            'createdAt': item.createdAt.toIso8601String(),
            'iouId': item.iouId,
            'paymentId': item.paymentId,
            'actorId': item.actorId,
          },
        )
        .toList(),
    'reminders': {
      'enabled': reminders.enabled,
      'intervals': reminders.intervals,
      'hour': reminders.hour,
      'minute': reminders.minute,
      'timezone': reminders.timezone,
    },
  };

  static List<T> _list<T>(
    Map<String, dynamic> json,
    String key,
    T Function(Map<String, dynamic>) decode,
  ) {
    final values = json[key] as List<dynamic>;
    return values
        .map((value) => decode(Map<String, dynamic>.from(value as Map)))
        .toList();
  }

  static T _enumValue<T extends Enum>(List<T> values, dynamic value) {
    return values.firstWhere((item) => item.name == value);
  }

  static DateTime _date(dynamic value) => DateTime.parse(value as String);

  static ReminderSettings _remindersFromJson(Map<String, dynamic> json) {
    return ReminderSettings(
      enabled: json['enabled'] as bool,
      intervals: List<int>.from(json['intervals'] as List),
      hour: json['hour'] as int,
      minute: json['minute'] as int,
      timezone: json['timezone'] as String,
    );
  }
}
