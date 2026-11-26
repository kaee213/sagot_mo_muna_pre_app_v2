import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../state/providers.dart';
import '../common/widgets.dart';

class CircleScreen extends ConsumerStatefulWidget {
  const CircleScreen({super.key});

  @override
  ConsumerState<CircleScreen> createState() => _CircleScreenState();
}

class _CircleScreenState extends ConsumerState<CircleScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(appStoreProvider);
    final query = _searchController.text.toLowerCase();
    final friends = store.friends
        .where((friend) => friend.name.toLowerCase().contains(query))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your circle'),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => context.go('/groups/create'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'Search friends',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Text(
                  'Our circle · ${friends.length} friends',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => context.go('/add-friend'),
                  icon: const Icon(Icons.person_add_outlined, size: 18),
                  label: const Text('Add friend'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  for (final friend in friends)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Avatar(user: friend),
                        title: Text(friend.name),
                        subtitle: Text(friend.username),
                        trailing: Text(
                          _balanceLabel(store.balanceWith(friend.id)),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: store.balanceWith(friend.id) >= 0
                                ? const Color(0xFF184830)
                                : const Color(0xFFB4472F),
                          ),
                        ),
                        onTap: () => context.go('/friend/${friend.id}'),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(
              title: 'Groups',
              actionLabel: 'Create group',
              onAction: () => context.go('/groups/create'),
            ),
            const SizedBox(height: 10),
            for (final circle in store.circles)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => context.go('/groups/${circle.id}'),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0F0D8),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(circle.icon, style: const TextStyle(fontSize: 22)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              circle.name,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            Text(
                              '${circle.memberIds.length} members',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go('/iou/new'),
        backgroundColor: const Color(0xFF184830),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Add an IOU'),
      ),
    );
  }

  String _balanceLabel(double amount) {
    if (amount.abs() < 0.005) return 'Settled';
    return amount > 0
        ? '+${AppFormat.money(amount)}'
        : AppFormat.money(amount);
  }
}
