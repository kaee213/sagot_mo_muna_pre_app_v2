import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/providers.dart';
import '../common/widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final me = store.currentUser.id;
    final overdue = store.overdueIOUS.take(3).toList();
    final friends = store.friends.take(6).toList();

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
            BigBalanceCard(amount: store.overallNetBalance()),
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
            const SizedBox(height: 18),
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
