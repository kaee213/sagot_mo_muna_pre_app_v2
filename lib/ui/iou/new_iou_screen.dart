import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../common/dialogs.dart';
import '../common/widgets.dart';

class NewIOUScreen extends ConsumerStatefulWidget {
  const NewIOUScreen({super.key});

  @override
  ConsumerState<NewIOUScreen> createState() => _NewIOUScreenState();
}

class _NewIOUScreenState extends ConsumerState<NewIOUScreen> {
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  final _amountController = TextEditingController();
  final Map<String, TextEditingController> _splitControllers = {};

  late String _payerId;
  late List<String> _participants;
  late SplitType _splitType;
  DateTime? _dueDate;
  bool _remindersEnabled = true;
  bool _initialized = false;

  @override
  void dispose() {
    _noteController.dispose();
    _amountController.dispose();
    for (final controller in _splitControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _initialize(AppStoreSnapshot snapshot) {
    if (_initialized) return;
    _payerId = snapshot.me;
    _participants = snapshot.friends.take(2).map((user) => user.id).toList();
    _splitType = snapshot.initialSplit;
    _initialized = true;
  }

  double get _amount => double.tryParse(_amountController.text) ?? 0;

  Map<String, double> _computedSplits() {
    if (_participants.isEmpty) return {};
    if (_splitType == SplitType.equal) {
      final per = double.parse((_amount / _participants.length).toStringAsFixed(2));
      final splits = <String, double>{
        for (final id in _participants) id: per,
      };
      final assigned = splits.values.fold(0.0, (sum, value) => sum + value);
      final last = _participants.last;
      splits[last] = double.parse(
        (splits[last]! + (_amount - assigned)).toStringAsFixed(2),
      );
      return splits;
    }
    return {
      for (final id in _participants)
        id: double.tryParse(_splitControllers[id]?.text ?? '') ?? 0,
    };
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 3)),
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Optional due date',
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final splits = _computedSplits();
    final sum = splits.values.fold(0.0, (total, value) => total + value);
    if ((sum - _amount).abs() > 0.011) {
      await showInfoDialog(
        context: context,
        title: 'Splits do not add up',
        message:
            'Custom split total is ${AppFormat.money(sum)} but the IOU is ${AppFormat.money(_amount)}.',
      );
      return;
    }
    final id = ref.read(appStoreProvider).createIOU(
          note: _noteController.text,
          amount: _amount,
          payerId: _payerId,
          participantIds: _participants,
          splitType: _splitType,
          splits: splits,
          dueDate: _dueDate,
          remindersEnabled: _remindersEnabled,
        );
    if (mounted) context.go('/iou/$id');
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(appStoreProvider);
    final initialSplit = GoRouterState.of(context).uri.queryParameters['split'] ==
            'custom'
        ? SplitType.custom
        : SplitType.equal;
    _initialize(
      AppStoreSnapshot(
        me: store.currentUser.id,
        friends: store.friends,
        initialSplit: initialSplit,
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('New IOU')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'How much?',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      hintText: '0.00',
                      prefixText: '₱ ',
                      prefixStyle: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forest,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                    ),
                    validator: (value) {
                      final amount = double.tryParse(value ?? '');
                      if (amount == null || amount <= 0) {
                        return 'Enter an amount greater than zero';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'What was it for?',
                      hintText: 'milk tea, jeep fare, Isang kaha...',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Add a short note'
                        : null,
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Paid by',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _payerId,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                    items: [
                      for (final user in [store.currentUser, ...store.friends])
                        DropdownMenuItem(
                          value: user.id,
                          child: Text(
                            user.id == store.currentUser.id
                                ? 'You (${user.name})'
                                : user.name,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _payerId = value);
                    },
                  ),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Text(
                        'Split between',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: () => context.go('/add-friend'),
                        icon: const Icon(Icons.person_add_outlined, size: 18),
                        label: const Text('Add person'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final friend in store.friends)
                        FilterChip(
                          avatar: Avatar(user: friend, size: 26),
                          label: Text(friend.name),
                          selected: _participants.contains(friend.id),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _participants.add(friend.id);
                              } else {
                                _participants.remove(friend.id);
                              }
                            });
                          },
                        ),
                      FilterChip(
                        avatar: Avatar(user: store.currentUser, size: 26),
                        label: Text('${store.currentUser.name} (you)'),
                        selected: _participants.contains(store.currentUser.id),
                        onSelected: (selected) {
                          setState(() {
                            if (selected) {
                              _participants.add(store.currentUser.id);
                            } else {
                              _participants.remove(store.currentUser.id);
                            }
                          });
                        },
                      ),
                    ],
                  ),
                  if (_participants.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Pick at least one person.',
                        style: TextStyle(color: AppColors.danger, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 22),
                  SegmentedButton<SplitType>(
                    segments: const [
                      ButtonSegment(
                        value: SplitType.equal,
                        label: Text('Equal split'),
                        icon: Icon(Icons.group),
                      ),
                      ButtonSegment(
                        value: SplitType.custom,
                        label: Text('Custom split'),
                        icon: Icon(Icons.tune),
                      ),
                    ],
                    selected: {_splitType},
                    onSelectionChanged: (selection) {
                      setState(() => _splitType = selection.first);
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_splitType == SplitType.equal)
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          for (final id in _participants)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                children: [
                                  Avatar(user: store.getUser(id), size: 30),
                                  const SizedBox(width: 10),
                                  Text(store.getUser(id).name),
                                  const Spacer(),
                                  Text(
                                    AppFormat.money(_computedSplits()[id] ?? 0),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.forest,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    )
                  else
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          for (final id in _participants)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  Avatar(user: store.getUser(id), size: 30),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(store.getUser(id).name),
                                  ),
                                  SizedBox(
                                    width: 130,
                                    child: TextFormField(
                                      controller:
                                          _splitControllers.putIfAbsent(
                                        id,
                                        () => TextEditingController(),
                                      ),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      textAlign: TextAlign.right,
                                      decoration: const InputDecoration(
                                        hintText: '0.00',
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 22),
                  AppCard(
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.calendar_today_outlined),
                          title: Text(
                            _dueDate == null
                                ? 'Add due date (optional)'
                                : 'Due ${AppFormat.dateString(_dueDate!)}',
                          ),
                          trailing: _dueDate == null
                              ? const Icon(Icons.chevron_right)
                              : IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () =>
                                      setState(() => _dueDate = null),
                                ),
                          onTap: _pickDueDate,
                        ),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.notifications_outlined),
                          title: const Text('Reminders'),
                          subtitle: const Text('Gentle nudges on the due date'),
                          value: _remindersEnabled,
                          onChanged: (value) =>
                              setState(() => _remindersEnabled = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _participants.isEmpty ? null : _save,
                    child: const Text('Save IOU'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AppStoreSnapshot {
  final String me;
  final List<AppUser> friends;
  final SplitType initialSplit;

  const AppStoreSnapshot({
    required this.me,
    required this.friends,
    required this.initialSplit,
  });
}
