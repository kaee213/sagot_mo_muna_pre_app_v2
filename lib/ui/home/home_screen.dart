import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../common/widgets.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _showYouOwe = true;

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(appStoreProvider);
    final me = store.currentUser.id;
    final overdue = store.overdueIOUS.take(3).toList();
    final friends = store.friends.take(6).toList();
    final ious =
        store.openIOUS
            .where(
              (iou) => iou.payerId == me || iou.participantIds.contains(me),
            )
            .toList()
          ..sort((a, b) {
            final aDue = a.dueDate;
            final bDue = b.dueDate;
            if (aDue == null && bDue == null) return 0;
            if (aDue == null) return 1;
            if (bDue == null) return -1;
            return aDue.compareTo(bDue);
          });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sagot Mo Muna Pre'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Avatar(user: store.currentUser, size: 38),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          children: [
            BigBalanceCard(
              youOwe: store.totalCurrentUserOwes(),
              owedToYou: store.totalOwedToCurrentUser(),
              showingYouOwe: _showYouOwe,
              onViewChanged: (showYouOwe) {
                setState(() => _showYouOwe = showYouOwe);
              },
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/iou/new'),
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('New IOU'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/iou/new?split=custom'),
                    icon: const Icon(Icons.tune),
                    label: const Text('Custom split'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
            SectionHeader(title: 'Your IOUs'),
            const SizedBox(height: 10),
            if (ious.isEmpty)
              const AppCard(
                child: EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No open IOUs',
                  message: 'New IOUs will show up here.',
                ),
              )
            else
              for (final iou in ious)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _HomeIOUCard(
                    iou: iou,
                    person: store.getUser(
                      iou.payerId == me
                          ? (iou.participantIds.isEmpty
                                ? me
                                : iou.participantIds.first)
                          : iou.payerId,
                    ),
                    counterpartyNames: iou.payerId == me
                        ? iou.participantIds
                              .where((id) => id != me)
                              .map((id) => store.getUser(id).name)
                              .join(', ')
                        : store.getUser(iou.payerId).name,
                    amount: iou.payerId == me
                        ? store.totalRemainingForIOU(iou.id)
                        : store.remainingFor(iou.id, me),
                    isOwedToYou: iou.payerId == me,
                    onTap: () => context.go('/iou/${iou.id}'),
                  ),
                ),
            const SizedBox(height: 16),
            SectionHeader(
              title: 'Overdue',
              actionLabel: 'View all',
              onAction: () => context.go('/overdue'),
            ),
            const SizedBox(height: 10),
            if (overdue.isEmpty)
              const AppCard(
                child: EmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'No overdue IOUs',
                  message: 'Nice. Walang need i-follow up ngayon.',
                ),
              )
            else
              Column(
                children: [
                  for (final iou in overdue)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: IOUTile(
                        iou: iou,
                        person: store.getUser(
                          iou.payerId == me
                              ? iou.participantIds.first
                              : iou.payerId,
                        ),
                        remaining: store.totalRemainingForIOU(iou.id),
                        onTap: () => context.go('/iou/${iou.id}'),
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 26),
            SectionHeader(
              title: 'Your circle',
              actionLabel: 'See all',
              onAction: () => context.go('/circle'),
            ),
            const SizedBox(height: 10),
            AppCard(
              child: SizedBox(
                height: 92,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: friends.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final friend = friends[index];
                    final balance = store.balanceWith(friend.id);
                    return GestureDetector(
                      onTap: () => context.go('/friend/${friend.id}'),
                      child: Column(
                        children: [
                          Avatar(user: friend, size: 50),
                          const SizedBox(height: 7),
                          Text(
                            friend.name,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            balance >= 0
                                ? '+${AppFormat.money(balance)}'
                                : AppFormat.money(balance),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: balance >= 0
                                  ? AppColors.forest
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 26),
            SectionHeader(
              title: 'The story so far',
              actionLabel: 'History',
              onAction: () => context.go('/history'),
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  for (final item in store.activity.take(3))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(
                              color: AppColors.limePale,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.receipt_long_outlined,
                              size: 17,
                              color: AppColors.forest,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                Text(
                                  '${item.detail} · ${AppFormat.relativeDate(item.createdAt)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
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
          ],
        ),
      ),
    );
  }
}

class _HomeIOUCard extends StatelessWidget {
  final IOU iou;
  final AppUser person;
  final String counterpartyNames;
  final double amount;
  final bool isOwedToYou;
  final VoidCallback onTap;

  const _HomeIOUCard({
    required this.iou,
    required this.person,
    required this.counterpartyNames,
    required this.amount,
    required this.isOwedToYou,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dueDate = iou.dueDate;
    final dueLabel = dueDate == null
        ? 'No due date'
        : iou.isOverdue
        ? AppFormat.overdueLabel(dueDate)
        : AppFormat.dateString(dueDate);

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Avatar(user: person, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      iou.note,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${isOwedToYou ? 'Owed to you by' : 'You owe'} $counterpartyNames',
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                AppFormat.money(amount),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: isOwedToYou ? AppColors.forest : AppColors.danger,
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: _IOUDateInfo(
                  label: 'DUE',
                  value: dueLabel,
                  isOverdue: iou.isOverdue,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _IOUDateInfo(
                  label: 'ADDED',
                  value: AppFormat.dateString(iou.createdAt),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IOUDateInfo extends StatelessWidget {
  final String label;
  final String value;
  final bool isOverdue;

  const _IOUDateInfo({
    required this.label,
    required this.value,
    this.isOverdue = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: isOverdue ? AppColors.danger : AppColors.ink,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
