import 'package:cloud_firestore/cloud_firestore.dart';

import 'models.dart';

/// Real backend adapter. It is not used while AppConfig.useMockBackend is true,
/// but the mapping is ready so wiring Firestore later is mostly configuration.
class FirestoreRepository {
  FirestoreRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _ious =>
      _firestore.collection('ious');
  CollectionReference<Map<String, dynamic>> get _payments =>
      _firestore.collection('payments');
  CollectionReference<Map<String, dynamic>> get _circles =>
      _firestore.collection('circles');
  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');
  CollectionReference<Map<String, dynamic>> get _activity =>
      _firestore.collection('activity');

  Future<void> createIOU(IOU iou) => _ious.doc(iou.id).set(iouToJson(iou));

  Future<void> updateIOU(IOU iou) =>
      _ious.doc(iou.id).update(iouToJson(iou));

  Future<void> recordPayment(Payment payment) =>
      _payments.doc(payment.id).set(paymentToJson(payment));

  Future<void> createCircle(CircleModel circle) =>
      _circles.doc(circle.id).set({
        'name': circle.name,
        'icon': circle.icon,
        'memberUids': circle.memberIds,
        'createdAt': Timestamp.fromDate(circle.createdAt),
      });

  Future<void> updateUsername(String uid, String username) =>
      _users.doc(uid).update({'username': username});

  Stream<List<IOU>> watchIOUS() {
    return _ious.snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => iouFromJson(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<Payment>> watchPayments() {
    return _payments.snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => paymentFromJson(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<ActivityItem>> watchActivity() {
    return _activity.snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => activityFromJson(doc.id, doc.data()))
              .toList(),
        );
  }

  Map<String, dynamic> iouToJson(IOU iou) => {
        'payerUid': iou.payerId,
        'participantUids': iou.participantIds,
        'note': iou.note,
        'amount': iou.amount,
        'currency': 'PHP',
        'splitType': iou.splitType.name,
        'splits': iou.splits,
        'createdAt': Timestamp.fromDate(iou.createdAt),
        'dueDate': iou.dueDate == null
            ? null
            : Timestamp.fromDate(iou.dueDate!),
        'remindersEnabled': iou.remindersEnabled,
        'status': iou.status.name,
        'circleId': iou.circleId,
      };

  IOU iouFromJson(String id, Map<String, dynamic> json) {
    return IOU(
      id: id,
      payerId: json['payerUid'] as String,
      participantIds: List<String>.from(json['participantUids'] as List),
      note: json['note'] as String? ?? '',
      amount: (json['amount'] as num).toDouble(),
      splitType: json['splitType'] == 'custom'
          ? SplitType.custom
          : SplitType.equal,
      splits: (json['splits'] as Map<String, dynamic>?)?.map(
            (key, value) => MapEntry(key, (value as num).toDouble()),
          ) ??
          {},
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      dueDate: json['dueDate'] == null
          ? null
          : (json['dueDate'] as Timestamp).toDate(),
      remindersEnabled: json['remindersEnabled'] as bool? ?? true,
      status: IOUStatus.values.firstWhere(
        (status) => status.name == json['status'],
        orElse: () => IOUStatus.open,
      ),
      circleId: json['circleId'] as String?,
    );
  }

  Map<String, dynamic> paymentToJson(Payment payment) => {
        'iouId': payment.iouId,
        'fromUid': payment.fromId,
        'toUid': payment.toId,
        'forUid': payment.forUserId,
        'amount': payment.amount,
        'paidAt': Timestamp.fromDate(payment.paidAt),
        'note': payment.note,
        'type': payment.type.name,
        'receiptNo': payment.receiptNo,
        'offsetIouIds': payment.offsetIouIds,
        'immutable': true,
      };

  Payment paymentFromJson(String id, Map<String, dynamic> json) {
    return Payment(
      id: id,
      iouId: json['iouId'] as String,
      fromId: json['fromUid'] as String,
      toId: json['toUid'] as String,
      forUserId: json['forUid'] as String?,
      amount: (json['amount'] as num).toDouble(),
      paidAt: (json['paidAt'] as Timestamp).toDate(),
      note: json['note'] as String?,
      type: json['type'] == 'settlement'
          ? PaymentType.settlement
          : PaymentType.payment,
      receiptNo: json['receiptNo'] as String? ?? '',
      offsetIouIds: List<String>.from(json['offsetIouIds'] as List? ?? []),
    );
  }

  ActivityItem activityFromJson(String id, Map<String, dynamic> json) {
    return ActivityItem(
      id: id,
      type: ActivityType.values.firstWhere(
        (type) => type.name == json['type'],
        orElse: () => ActivityType.iouCreated,
      ),
      title: json['title'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      createdAt: json['createdAt'] == null
          ? DateTime.now()
          : (json['createdAt'] as Timestamp).toDate(),
      iouId: json['iouId'] as String?,
      paymentId: json['paymentId'] as String?,
      actorId: json['actorUid'] as String?,
    );
  }
}
