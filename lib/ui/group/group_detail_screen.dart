import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/providers.dart';
import '../common/dialogs.dart';
import '../common/widgets.dart';

class GroupDetailScreen extends ConsumerWidget {
  final String circleId;

  const GroupDetailScreen({super.key, required this.circleId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final circle = store.circleById(circleId);
    if (circle == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Group')),
        body: const Center(child: Text('Group not found.')),
      );
    }

    final balances = store.balancesForCircle(circleId);
    final transfers = store.simplifiedTransfers(circleId: circleId);
    final applied = store.planApplied;

    return Scaffold(
      appBar: AppBar(title: Text(circle.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(circle.icon, style: const TextStyle(fontSize: 30)),
                  const SizedBox(height: 10),
                  Text(
                    circle.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${circle.memberIds.length} members · ${store.ious.where((iou) => iou.circleId == circleId).length} IOUs',
                    style: const TextStyle(color: Color(0xFFD7E5DA)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: 'Running balances'),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  for (final memberId in circle.memberIds)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          Avatar(user: store.getUser(memberId), size: 36),
                          const SizedBox(width: 10),
                          Expanded(child: Text(store.getUser(memberId).name)),
                          Text(
                            _signed(balances[memberId] ?? 0),
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: (balances[memberId] ?? 0) >= 0
                                  ? AppColors.forest
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: 'Simplify debts'),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(
                          color: AppColors.lime,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_outlined,
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Fewer transfers. Same balance.',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (transfers.isEmpty)
                    const EmptyState(
                      icon: Icons.check_circle_outline,
                      title: 'All settled',
                      message: 'No transfers needed for this group.',
                    )
                  else
                    Column(
                      children: [
                        for (final transfer in transfers)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.canvas,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Avatar(
                                    user: store.getUser(transfer.fromId),
                                    size: 32,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(store.getUser(transfer.fromId).name),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.arrow_forward,
                                    size: 16,
                                    color: AppColors.sage,
                                  ),
                                  const SizedBox(width: 8),
                                  Avatar(
                                    user: store.getUser(transfer.toId),
                                    size: 32,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(store.getUser(transfer.toId).name),
                                  ),
                                  Text(
                                    AppFormat.money(transfer.amount),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.forest,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: applied || transfers.isEmpty
                        ? null
                        : () async {
                            final confirmed = await showConfirmDialog(
                              context: context,
                              title: 'Apply simplified plan?',
                              message:
                                  'This records the suggested transfers as immutable settlement payments in history.',
                              confirmLabel: 'Apply plan',
                            );
                            if (confirmed) {
                              ref
                                  .read(appStoreProvider)
                                  .applySimplifiedPlan(circleId: circleId);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Settlement plan applied and recorded.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                    icon: const Icon(Icons.auto_awesome_outlined),
                    label: Text(applied ? 'Plan applied' : 'Apply simplified plan'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => context.go('/history'),
              icon: const Icon(Icons.history),
              label: const Text('View payment history'),
            ),
          ],
        ),
      ),
    );
  }

  String _signed(double amount) {
    if (amount.abs() < 0.005) return '₱0.00';
    return amount > 0
        ? '+${AppFormat.money(amount)}'
        : AppFormat.money(amount);
  }
}
