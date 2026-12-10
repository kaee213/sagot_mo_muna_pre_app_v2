import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../data/models.dart';
import '../data/private_user_data.dart';
import '../data/seed.dart';
import '../data/firestore_repository.dart';
import '../services/auth_service.dart';
import '../services/balance_service.dart';
import '../services/notification_service.dart';
import '../services/profile_store.dart';

class AppStore extends ChangeNotifier {
  AppStore({
    this.profileStore,
    this.authService,
    this.firestoreRepository,
    bool useSeedData = true,
  }) : _useSeedData = useSeedData,
       _users = useSeedData ? List<AppUser>.from(SeedData.users) : [],
       _ious = useSeedData ? SeedData.buildIOUS() : [],
       _payments = useSeedData ? SeedData.buildPayments() : [],
       _circles = useSeedData ? SeedData.buildCircles() : [],
       _requests = useSeedData ? SeedData.buildRequests() : [],
       _activity = useSeedData ? SeedData.buildActivity() : [] {
    if (_useSeedData) _restoreProfile();
    _scheduleAllReminders();
  }

  final ProfileStore? profileStore;
  final AuthService? authService;
  final FirestoreRepository? firestoreRepository;
  final bool _useSeedData;
  final NotificationService _notifications = NotificationService.instance;
  final Uuid _uuid = const Uuid();

  final List<AppUser> _users;
  final List<IOU> _ious;
  final List<Payment> _payments;
  final List<CircleModel> _circles;
  final List<FriendRequest> _requests;
  final List<ActivityItem> _activity;
  ReminderSettings _reminders = const ReminderSettings();
  String? _currentUserId;
  bool _onboarded = false;
  bool _planApplied = false;
  String? _persistenceError;
  Future<void> _saveQueue = Future<void>.value();

  // Profile / onboarding ----------------------------------------------------

  bool get isSignedIn => _currentUserId != null;
  bool get isOnboarded => _onboarded;
  String? get currentUserId => _currentUserId;
  bool get isLiveBackend => firestoreRepository != null;
  String? get persistenceError => _persistenceError;

  AppUser get currentUser => _users.firstWhere(
    (user) => user.id == (_currentUserId ?? SeedData.me),
    orElse: () => _users.first,
  );

  /// Restores the name saved on this device so returning users skip onboarding.
  void _restoreProfile() {
    final saved = profileStore?.name;
    if (saved == null) return;
    _currentUserId = SeedData.me;
    _onboarded = true;
    _applyName(saved);
  }

  Future<void> completeOnboarding(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    _currentUserId = SeedData.me;
    _applyName(clean);
    _onboarded = true;
    notifyListeners();
    await profileStore?.saveName(clean);
  }

  Future<void> signInWithGoogle() async {
    final service = authService;
    if (service == null) {
      throw StateError('Google sign-in is not configured.');
    }
    await initializeUser(await service.signInWithGoogle());
  }

  Future<void> initializeUser(AuthResult result) async {
    final repository = firestoreRepository;
    if (repository == null) {
      throw StateError('Firebase data storage is not configured.');
    }

    _currentUserId = result.uid;
    final name = result.displayName.trim().isEmpty
        ? result.email.split('@').first
        : result.displayName.trim();
    final username = _usernameFor(name);
    final current = AppUser(
      id: result.uid,
      name: name,
      username: username,
      avatarColor: 0xFF184830,
      isCurrentUser: true,
    );

    try {
      final saved = await repository.loadPrivateData(result.uid);
      if (saved == null) {
        _users
          ..clear()
          ..add(current);
        _ious.clear();
        _payments.clear();
        _circles.clear();
        _requests.clear();
        _activity.clear();
        _reminders = const ReminderSettings();
        await repository.saveUserProfile(
          uid: result.uid,
          displayName: name,
          email: result.email,
          username: username,
        );
        await repository.savePrivateData(result.uid, _privateData().toJson());
      } else {
        final data = PrivateUserData.fromJson(saved);
        _users
          ..clear()
          ..addAll(data.users);
        _ious
          ..clear()
          ..addAll(data.ious);
        _payments
          ..clear()
          ..addAll(data.payments);
        _circles
          ..clear()
          ..addAll(data.circles);
        _requests
          ..clear()
          ..addAll(data.requests);
        _activity
          ..clear()
          ..addAll(data.activity);
        _reminders = data.reminders;
        final userIndex = _users.indexWhere((user) => user.id == result.uid);
        if (userIndex == -1) {
          _users.insert(0, current);
        } else {
          _users[userIndex] = current;
        }
        await repository.saveUserProfile(
          uid: result.uid,
          displayName: name,
          email: result.email,
          username: current.username,
        );
      }
      _onboarded = true;
      _persistenceError = null;
      _scheduleAllReminders();
      notifyListeners();
    } catch (error) {
      _currentUserId = null;
      _onboarded = false;
      rethrow;
    }
  }

  PrivateUserData _privateData() => PrivateUserData(
    users: _users,
    ious: _ious,
    payments: _payments,
    circles: _circles,
    requests: _requests,
    activity: _activity,
    reminders: _reminders,
  );

  void _persistPrivateData() {
    final repository = firestoreRepository;
    final userId = _currentUserId;
    if (repository == null || userId == null) return;
    final data = _privateData().toJson();
    _saveQueue = _saveQueue.then((_) async {
      try {
        await repository.savePrivateData(userId, data);
        _persistenceError = null;
      } catch (error, stackTrace) {
        _persistenceError = 'Could not save your data: $error';
        debugPrint('Firestore save failed: $error\n$stackTrace');
      }
      notifyListeners();
    });
  }

  void _applyName(String name) {
    final updated = currentUser.copyWith(
      name: name,
      username: _usernameFor(name),
      isCurrentUser: true,
    );
    final index = _users.indexWhere((user) => user.id == updated.id);
    if (index != -1) _users[index] = updated;
  }

  /// Builds a handle from the display name, avoiding the seeded friends.
  String _usernameFor(String name) {
    final base = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final root = base.isEmpty ? 'friend' : base;
    var candidate = root;
    var suffix = 1;
    while (_users.any(
      (user) =>
          user.id != SeedData.me &&
          user.username.replaceFirst('@', '').toLowerCase() == candidate,
    )) {
      suffix++;
      candidate = '$root$suffix';
    }
    return '@$candidate';
  }

  Future<void> signOut() async {
    await authService?.signOut();
    await profileStore?.clear();
    _currentUserId = null;
    _onboarded = false;
    _persistenceError = null;
    if (_useSeedData) {
      _resetCurrentUser();
    } else {
      _users.clear();
      _ious.clear();
      _payments.clear();
      _circles.clear();
      _requests.clear();
      _activity.clear();
    }
    notifyListeners();
  }

  void _resetCurrentUser() {
    final index = _users.indexWhere((user) => user.id == SeedData.me);
    if (index == -1) return;
    _users[index] = SeedData.users.firstWhere((user) => user.id == SeedData.me);
  }

  // Read helpers ------------------------------------------------------------

  List<AppUser> get users => List.unmodifiable(_users);
  List<IOU> get ious => List.unmodifiable(_ious);
  List<Payment> get payments => List.unmodifiable(_payments);
  List<CircleModel> get circles => List.unmodifiable(_circles);
  List<FriendRequest> get requests => List.unmodifiable(_requests);
  ReminderSettings get reminders => _reminders;
  bool get planApplied => _planApplied;

  List<AppUser> get friends =>
      _users.where((user) => user.id != _currentUserId).toList();

  List<IOU> get visibleIOUS =>
      _ious.where((iou) => iou.status != IOUStatus.deleted).toList();

  List<IOU> get openIOUS =>
      visibleIOUS.where((iou) => iou.status == IOUStatus.open).toList();

  List<IOU> get overdueIOUS => openIOUS.where((iou) => iou.isOverdue).toList();

  List<ActivityItem> get activity {
    final sorted = List<ActivityItem>.from(_activity)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(sorted);
  }

  AppUser getUser(String id) {
    return _users.firstWhere(
      (user) => user.id == id,
      orElse: () => const AppUser(
        id: 'unknown',
        name: 'Friend',
        username: '@friend',
        avatarColor: 0xFF90A890,
      ),
    );
  }

  AppUser? findUserByUsername(String username) {
    final clean = username.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
    for (final user in _users) {
      if (user.id == _currentUserId) continue;
      if (user.username.replaceFirst('@', '').toLowerCase() == clean) {
        return user;
      }
    }
    return null;
  }

  CircleModel? circleById(String id) {
    for (final circle in _circles) {
      if (circle.id == id) return circle;
    }
    return null;
  }

  List<IOU> iousForFriend(String friendId) {
    final meId = _currentUserId ?? SeedData.me;
    return visibleIOUS.where((iou) {
      final involvesMe =
          iou.payerId == meId || iou.participantIds.contains(meId);
      final involvesFriend =
          iou.payerId == friendId || iou.participantIds.contains(friendId);
      return involvesMe && involvesFriend;
    }).toList();
  }

  List<Payment> paymentsForIOU(String iouId) =>
      _payments.where((payment) => payment.iouId == iouId).toList();

  List<Payment> paymentsWithFriend(String friendId) {
    final meId = _currentUserId ?? SeedData.me;
    return _payments
        .where(
          (payment) =>
              (payment.fromId == meId && payment.toId == friendId) ||
              (payment.fromId == friendId && payment.toId == meId),
        )
        .toList();
  }

  double remainingFor(String iouId, String userId) {
    final iou = _ious.firstWhere(
      (item) => item.id == iouId,
      orElse: () => throw StateError('IOU not found'),
    );
    return BalanceService.remainingFor(
      iou: iou,
      userId: userId,
      payments: _payments,
    );
  }

  double totalRemainingForIOU(String iouId) {
    final iou = _ious.firstWhere(
      (item) => item.id == iouId,
      orElse: () => throw StateError('IOU not found'),
    );
    return BalanceService.totalRemaining(iou: iou, payments: _payments);
  }

  double balanceWith(String friendId) {
    final meId = _currentUserId ?? SeedData.me;
    final relevant = _ious.where((iou) {
      return (iou.payerId == meId && iou.participantIds.contains(friendId)) ||
          (iou.payerId == friendId && iou.participantIds.contains(meId));
    }).toList();
    final net = BalanceService.netBalances(
      ious: relevant,
      payments: _payments,
      memberIds: [meId, friendId],
    );
    return net[meId] ?? 0;
  }

  double overallNetBalance() {
    final meId = _currentUserId ?? SeedData.me;
    final net = BalanceService.netBalances(
      ious: openIOUS,
      payments: _payments,
      memberIds: _users.map((user) => user.id).toList(),
    );
    return net[meId] ?? 0;
  }

  double totalOwedToCurrentUser() {
    final meId = _currentUserId ?? SeedData.me;
    return openIOUS
        .where((iou) => iou.payerId == meId)
        .fold(0.0, (total, iou) => total + totalRemainingForIOU(iou.id));
  }

  double totalCurrentUserOwes() {
    final meId = _currentUserId ?? SeedData.me;
    return openIOUS
        .where(
          (iou) =>
              iou.payerId != meId && iou.participantIds.contains(meId),
        )
        .fold(0.0, (total, iou) => total + remainingFor(iou.id, meId));
  }

  Map<String, double> balancesForCircle(String circleId) {
    final circle = circleById(circleId);
    if (circle == null) return {};
    final members = circle.memberIds;
    final relevant = openIOUS.where((iou) {
      if (iou.circleId != null && iou.circleId != circleId) return false;
      return members.contains(iou.payerId) &&
          iou.participantIds.isNotEmpty &&
          iou.participantIds.every(members.contains);
    }).toList();
    return BalanceService.netBalances(
      ious: relevant,
      payments: _payments,
      memberIds: members,
    );
  }

  List<Transfer> simplifiedTransfers({String? circleId}) {
    final net = circleId == null
        ? BalanceService.netBalances(
            ious: openIOUS,
            payments: _payments,
            memberIds: _users.map((user) => user.id).toList(),
          )
        : balancesForCircle(circleId);
    return BalanceService.simplify(net);
  }

  // Mutations ---------------------------------------------------------------

  String createIOU({
    required String note,
    required double amount,
    required String payerId,
    required List<String> participantIds,
    required SplitType splitType,
    required Map<String, double> splits,
    DateTime? dueDate,
    bool remindersEnabled = true,
    String? circleId,
  }) {
    final id = 'iou-${_uuid.v4().substring(0, 8)}';
    final iou = IOU(
      id: id,
      payerId: payerId,
      participantIds: participantIds,
      note: note.trim().isEmpty ? 'Shared expense' : note.trim(),
      amount: amount,
      splitType: splitType,
      splits: splits,
      createdAt: DateTime.now(),
      dueDate: dueDate,
      remindersEnabled: remindersEnabled,
      circleId: circleId,
    );
    _ious.add(iou);
    _activity.add(
      ActivityItem(
        id: 'act-$id',
        type: ActivityType.iouCreated,
        title: 'IOU added · ₱${amount.toStringAsFixed(2)}',
        detail: '${getUser(payerId).name} paid for ${note.trim()}',
        createdAt: DateTime.now(),
        iouId: id,
        actorId: payerId,
      ),
    );
    unawaited(_notifications.scheduleIOU(iou: iou, settings: _reminders));
    _planApplied = false;
    notifyListeners();
    _persistPrivateData();
    return id;
  }

  void updateIOU(IOU updated) {
    final index = _ious.indexWhere((iou) => iou.id == updated.id);
    if (index == -1) return;
    _ious[index] = updated;
    _activity.add(
      ActivityItem(
        id: 'act-${_uuid.v4()}',
        type: ActivityType.iouEdited,
        title: 'IOU details updated',
        detail: updated.note,
        createdAt: DateTime.now(),
        iouId: updated.id,
        actorId: _currentUserId,
      ),
    );
    unawaited(_notifications.scheduleIOU(iou: updated, settings: _reminders));
    _planApplied = false;
    notifyListeners();
    _persistPrivateData();
  }

  void deleteIOU(String id) {
    final index = _ious.indexWhere((iou) => iou.id == id);
    if (index == -1) return;
    if (_payments.any((payment) => payment.iouId == id)) {
      throw StateError('IOUs with payments cannot be deleted.');
    }
    final updated = _ious[index].copyWith(status: IOUStatus.deleted);
    _ious[index] = updated;
    _activity.add(
      ActivityItem(
        id: 'act-${_uuid.v4()}',
        type: ActivityType.iouDeleted,
        title: 'IOU deleted',
        detail: updated.note,
        createdAt: DateTime.now(),
        iouId: id,
        actorId: _currentUserId,
      ),
    );
    unawaited(_notifications.cancelIOU(id));
    _planApplied = false;
    notifyListeners();
    _persistPrivateData();
  }

  void recordPayment({
    required String iouId,
    required String fromId,
    required String forUserId,
    required double amount,
    String? note,
  }) {
    final index = _ious.indexWhere((iou) => iou.id == iouId);
    if (index == -1) return;
    final iou = _ious[index];
    final remaining = BalanceService.remainingFor(
      iou: iou,
      userId: forUserId,
      payments: _payments,
    );
    if (amount <= 0) throw StateError('Amount must be greater than zero.');
    if (amount > remaining + 0.005) {
      throw StateError('Amount is greater than the remaining balance.');
    }

    final payment = Payment(
      id: 'pay-${_uuid.v4().substring(0, 8)}',
      iouId: iouId,
      fromId: fromId,
      toId: iou.payerId,
      forUserId: forUserId,
      amount: amount,
      paidAt: DateTime.now(),
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      receiptNo: 'SK-C${220 + _payments.length}',
    );
    _payments.add(payment);
    _activity.add(
      ActivityItem(
        id: 'act-${payment.id}',
        type: ActivityType.paymentRecorded,
        title: '${getUser(fromId).name} paid ₱${amount.toStringAsFixed(2)}',
        detail:
            '${iou.note}${payment.note == null ? '' : ' · ${payment.note}'}',
        createdAt: payment.paidAt,
        iouId: iouId,
        paymentId: payment.id,
        actorId: fromId,
      ),
    );

    if (BalanceService.totalRemaining(iou: iou, payments: _payments) <= 0.005) {
      _ious[index] = iou.copyWith(status: IOUStatus.settled);
      unawaited(_notifications.cancelIOU(iouId));
    } else {
      unawaited(_notifications.scheduleIOU(iou: iou, settings: _reminders));
    }
    _planApplied = false;
    notifyListeners();
    _persistPrivateData();
  }

  void toggleIOUReminders(String iouId) {
    final index = _ious.indexWhere((iou) => iou.id == iouId);
    if (index == -1) return;
    final updated = _ious[index].copyWith(
      remindersEnabled: !_ious[index].remindersEnabled,
    );
    _ious[index] = updated;
    if (updated.remindersEnabled) {
      unawaited(_notifications.scheduleIOU(iou: updated, settings: _reminders));
    } else {
      unawaited(_notifications.cancelIOU(iouId));
    }
    notifyListeners();
    _persistPrivateData();
  }

  void setFriendReminders(String friendId, bool enabled) {
    for (var index = 0; index < _ious.length; index++) {
      final iou = _ious[index];
      if (iou.participantIds.contains(friendId) || iou.payerId == friendId) {
        _ious[index] = iou.copyWith(remindersEnabled: enabled);
        if (enabled) {
          unawaited(
            _notifications.scheduleIOU(iou: _ious[index], settings: _reminders),
          );
        } else {
          unawaited(_notifications.cancelIOU(iou.id));
        }
      }
    }
    notifyListeners();
    _persistPrivateData();
  }

  bool friendRemindersEnabled(String friendId) {
    final relevant = _ious.where(
      (iou) => iou.participantIds.contains(friendId) || iou.payerId == friendId,
    );
    if (relevant.isEmpty) return true;
    return relevant.every((iou) => iou.remindersEnabled);
  }

  void updateReminderSettings(ReminderSettings settings) {
    _reminders = settings;
    _scheduleAllReminders();
    notifyListeners();
    _persistPrivateData();
  }

  void _scheduleAllReminders() {
    for (final iou in _ious) {
      if (iou.status != IOUStatus.open) {
        unawaited(_notifications.cancelIOU(iou.id));
      } else {
        unawaited(_notifications.scheduleIOU(iou: iou, settings: _reminders));
      }
    }
  }

  String? addFriendByUsername(String username) {
    if (isLiveBackend) {
      final clean = username.trim().replaceFirst(RegExp(r'^@'), '');
      if (clean.isEmpty) return null;
      final existing = findUserByUsername(clean);
      if (existing != null) return existing.id;
      final id = 'contact-${_uuid.v4()}';
      final contact = AppUser(
        id: id,
        name: clean,
        username: _usernameFor(clean),
        avatarColor: 0xFF90A890,
      );
      _users.add(contact);
      notifyListeners();
      _persistPrivateData();
      return id;
    }

    final user = findUserByUsername(username);
    if (user == null) return null;
    _requests.add(
      FriendRequest(
        id: 'req-${_uuid.v4().substring(0, 8)}',
        fromId: user.id,
        toUsername: user.username,
        status: 'sent',
        createdAt: DateTime.now(),
      ),
    );
    final circleIndex = _circles.indexWhere((c) => c.id == 'circle-friday');
    if (circleIndex != -1) {
      final circle = _circles[circleIndex];
      if (!circle.memberIds.contains(user.id)) {
        _circles[circleIndex] = CircleModel(
          id: circle.id,
          name: circle.name,
          icon: circle.icon,
          memberIds: [...circle.memberIds, user.id],
          createdAt: circle.createdAt,
        );
      }
    }
    notifyListeners();
    _persistPrivateData();
    return user.id;
  }

  String createCircle({
    required String name,
    required String icon,
    required List<String> memberIds,
  }) {
    final id = 'circle-${_uuid.v4().substring(0, 8)}';
    _circles.add(
      CircleModel(
        id: id,
        name: name.trim().isEmpty ? 'New circle' : name.trim(),
        icon: icon,
        memberIds: memberIds,
        createdAt: DateTime.now(),
      ),
    );
    _activity.add(
      ActivityItem(
        id: 'act-$id',
        type: ActivityType.circleCreated,
        title: 'Circle created',
        detail: name,
        createdAt: DateTime.now(),
        actorId: _currentUserId,
      ),
    );
    notifyListeners();
    _persistPrivateData();
    return id;
  }

  void _recordSettlementPayment({
    required IOU iou,
    required Transfer transfer,
    required String targetUserId,
    required double amount,
  }) {
    final payment = Payment(
      id: 'pay-${_uuid.v4().substring(0, 8)}',
      iouId: iou.id,
      fromId: transfer.fromId,
      toId: transfer.toId,
      forUserId: targetUserId,
      amount: amount,
      paidAt: DateTime.now(),
      note: 'Simplified settlement',
      type: PaymentType.settlement,
      receiptNo: 'SK-C${220 + _payments.length}',
      offsetIouIds: [iou.id],
    );
    _payments.add(payment);
    _activity.add(
      ActivityItem(
        id: 'act-${payment.id}',
        type: ActivityType.paymentRecorded,
        title:
            '${getUser(transfer.fromId).name} paid ₱${amount.toStringAsFixed(2)}',
        detail: '${iou.note} · Simplified settlement',
        createdAt: payment.paidAt,
        iouId: iou.id,
        paymentId: payment.id,
        actorId: transfer.fromId,
      ),
    );
  }

  void applySimplifiedPlan({String? circleId}) {
    final transfers = simplifiedTransfers(circleId: circleId);
    if (transfers.isEmpty) return;

    for (final transfer in transfers) {
      var left = transfer.amount;
      final candidates = openIOUS.where((iou) {
        final debtorOwesCreditor =
            iou.payerId == transfer.toId &&
            iou.participantIds.contains(transfer.fromId);
        final creditorOwedByDebtor =
            iou.payerId == transfer.fromId &&
            iou.participantIds.contains(transfer.toId);
        return debtorOwesCreditor || creditorOwedByDebtor;
      }).toList();

      for (final iou in candidates) {
        if (left <= 0.005) break;
        final targetUserId = iou.payerId == transfer.toId
            ? transfer.fromId
            : transfer.toId;
        final available = BalanceService.remainingFor(
          iou: iou,
          userId: targetUserId,
          payments: _payments,
        );
        if (available <= 0.005) continue;
        final amount = available < left ? available : left;
        _recordSettlementPayment(
          iou: iou,
          transfer: transfer,
          targetUserId: targetUserId,
          amount: amount,
        );
        left -= amount;
      }

      // A simplified transfer can pair two people who have no direct IOU
      // between them. Create a settlement IOU for that net transfer so the
      // payment still has an immutable home in history.
      if (left > 0.005) {
        final rounded = double.parse(left.toStringAsFixed(2));
        final synthetic = IOU(
          id: 'iou-simplified-${_uuid.v4().substring(0, 8)}',
          payerId: transfer.toId,
          participantIds: [transfer.fromId],
          note: 'Simplified settlement',
          amount: rounded,
          splitType: SplitType.equal,
          splits: {transfer.fromId: rounded},
          createdAt: DateTime.now(),
          circleId: circleId,
        );
        _ious.add(synthetic);
        _recordSettlementPayment(
          iou: synthetic,
          transfer: transfer,
          targetUserId: transfer.fromId,
          amount: rounded,
        );
      }
    }

    for (var index = 0; index < _ious.length; index++) {
      final iou = _ious[index];
      if (iou.status == IOUStatus.open &&
          BalanceService.totalRemaining(iou: iou, payments: _payments) <=
              0.005) {
        _ious[index] = iou.copyWith(status: IOUStatus.settledBySimplification);
        unawaited(_notifications.cancelIOU(iou.id));
      }
    }

    _activity.add(
      ActivityItem(
        id: 'act-${_uuid.v4()}',
        type: ActivityType.settlementApplied,
        title: 'Simplified plan applied',
        detail:
            '${transfers.length} transfer${transfers.length == 1 ? '' : 's'} recorded in history',
        createdAt: DateTime.now(),
        actorId: _currentUserId,
      ),
    );
    _planApplied = true;
    notifyListeners();
    _persistPrivateData();
  }
}
