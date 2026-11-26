import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../common/widgets.dart';

class FriendDetailScreen extends ConsumerWidget {
  final String friendId;

  const FriendDetailScreen({super.key, required this.friendId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final friend = store.getUser(friendId);
    final balance = store.balanceWith(friendId);
    final ious = store.iousForFriend(friendId);
    final payments = store.paymentsWithFriend(friendId);
    final reminders = store.friendRemindersEnabled(friendId);

    return Scaffold(
      appBar: AppBar(
        title: Text(friend.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => context.go('/iou/new'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Avatar(user: friend, size: 72),
                  const SizedBox(height: 12),
                  Text(
                    friend.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(friend.username, style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 16),
                  Text(
                    balance >= 0 ? 'Owes you' : 'You owe',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppFormat.money(balance.abs()),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: AppColors.forest,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Reminders for this friend'),
                subtitle: Text(
                  reminders
                      ? 'IOU reminders are on'
                      : 'No IOU reminders for ${friend.name}',
                ),
                value: reminders,
                onChanged: (value) =>
                    ref.read(appStoreProvider).setFriendReminders(friendId, value),
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'Open IOUs',
              actionLabel: 'Add IOU',
              onAction: () => context.go('/iou/new'),
            ),
            const SizedBox(height: 10),
            if (ious.where((iou) => iou.isOpen).isEmpty)
              const AppCard(
                child: EmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'No open IOUs',
                  message: 'You are all settled with this friend.',
                ),
              )
            else
              Column(
                children: [
                  for (final iou in ious.where((iou) => iou.isOpen))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: IOUTile(
                        iou: iou,
                        person: friend,
                        remaining: store.totalRemainingForIOU(iou.id),
                        onTap: () => context.go('/iou/${iou.id}'),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'History with ${friend.name}',
              actionLabel: 'Full history',
              onAction: () => context.go('/history'),
            ),
            const SizedBox(height: 10),
            AppCard(
              child: payments.isEmpty
                  ? const EmptyState(
                      icon: Icons.history,
                      title: 'No payments yet',
                      message: 'Payments will appear here once recorded.',
                    )
                  : Column(
                      children: [
                        for (final payment in payments.take(4))
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.lock_outline,
                                  size: 18,
                                  color: AppColors.sage,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '${payment.receiptNo} · ${payment.type.label}',
                                    style: Theme.of(context).textTheme.bodyMedium,
                                  ),
                                ),
                                Text(
                                  AppFormat.money(payment.amount),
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
            ),
          ],
        ),
      ),
    );
  }
}
