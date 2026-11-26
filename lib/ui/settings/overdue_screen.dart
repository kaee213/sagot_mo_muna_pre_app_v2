import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../state/providers.dart';
import '../common/widgets.dart';

class OverdueScreen extends ConsumerWidget {
  const OverdueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    final me = store.currentUser.id;
    final overdue = store.overdueIOUS;

    return Scaffold(
      appBar: AppBar(title: const Text('Overdue')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Text(
              'A little nudge, not an awkward chat.',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Needs a follow-up? Everything here has already passed its due date.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 22),
            if (overdue.isEmpty)
              const AppCard(
                child: EmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'No overdue IOUs',
                  message: 'Walang need i-follow up ngayon.',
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
          ],
        ),
      ),
    );
  }
}
