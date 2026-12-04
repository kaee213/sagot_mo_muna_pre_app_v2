import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../common/dialogs.dart';
import '../common/widgets.dart';

class IOUDetailScreen extends ConsumerWidget {
  final String iouId;

  const IOUDetailScreen({super.key, required this.iouId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);

    IOU? iou;
    for (final item in store.visibleIOUS) {
      if (item.id == iouId) iou = item;
    }
    if (iou == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('IOU details')),
        body: const Center(child: Text('This IOU no longer exists.')),
      );
    }
    final current = iou;

    final payments = store.paymentsForIOU(iouId);
    final totalRemaining = store.totalRemainingForIOU(iouId);
    final isSettled =
        current.status != IOUStatus.open && totalRemaining <= 0.005;
    final me = store.currentUser.id;

    Future<void> recordPayment(String fromId, String forUserId) async {
      final remaining = store.remainingFor(iouId, forUserId);
      final input = await showPaymentSheet(
        context: context,
        payerName: store.getUser(fromId).name,
        debtorName: store.getUser(forUserId).name,
        remaining: remaining,
        iouNote: current.note,
      );
      if (input == null) return;
      try {
        ref
            .read(appStoreProvider)
            .recordPayment(
              iouId: iouId,
              fromId: fromId,
              forUserId: forUserId,
              amount: input.amount,
              note: input.note ?? 'Bayad na pre',
            );
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Payment recorded in history.')),
          );
        }
      } catch (error) {
        if (context.mounted) {
          showInfoDialog(
            context: context,
            title: 'Payment not recorded',
            message: error.toString().replaceFirst('Exception: ', ''),
          );
        }
      }
    }

    Future<void> deleteIOU() async {
      final confirmed = await showConfirmDialog(
        context: context,
        title: 'Delete this IOU?',
        message:
            'Remove the unpaid IOU “${current.note}”. This cannot be undone. Payment history is never deleted.',
        confirmLabel: 'Delete IOU',
        destructive: true,
      );
      if (!confirmed) return;
      try {
        ref.read(appStoreProvider).deleteIOU(iouId);
        if (context.mounted) context.go('/home');
      } catch (error) {
        if (context.mounted) {
          showInfoDialog(
            context: context,
            title: 'Cannot delete',
            message: error.toString().replaceFirst('Exception: ', ''),
          );
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('IOU details'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.go('/iou/$iouId/edit'),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: deleteIOU,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    current.payerId == me ? 'Owed to you' : 'You owe',
                    style: const TextStyle(
                      color: AppColors.lime,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AppFormat.money(totalRemaining),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    current.note,
                    style: const TextStyle(color: Color(0xFFD7E5DA)),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      StatusPill(
                        label: isSettled ? 'Settled' : current.status.label,
                        color: isSettled
                            ? AppColors.lime
                            : current.isOverdue
                            ? const Color(0xFFF8DDD7)
                            : AppColors.lime,
                        textColor: current.isOverdue && !isSettled
                            ? AppColors.danger
                            : AppColors.forest,
                      ),
                      const SizedBox(width: 8),
                      if (current.isOverdue)
                        Text(
                          AppFormat.overdueLabel(current.dueDate!),
                          style: const TextStyle(
                            color: Color(0xFFFFD8D2),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                children: [
                  InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Created',
                    value: AppFormat.dateString(current.createdAt),
                  ),
                  const SizedBox(height: 12),
                  InfoRow(
                    icon: Icons.event_outlined,
                    label: 'Due date',
                    value: current.dueDate == null
                        ? 'None'
                        : AppFormat.dateString(current.dueDate!),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.notifications_outlined),
                    title: const Text('Reminders'),
                    subtitle: const Text('On date, then 1 / 3 / 7 days'),
                    value: current.remindersEnabled,
                    onChanged: (_) => ref
                        .read(appStoreProvider)
                        .toggleIOUReminders(current.id),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SectionHeader(title: 'The story so far'),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TimelineItem(
                    icon: Icons.add_circle_outline,
                    title: 'IOU added · ${AppFormat.money(current.amount)}',
                    subtitle:
                        '${store.getUser(current.payerId).name} paid for ${current.note}',
                    date: current.createdAt,
                    isLast: payments.isEmpty,
                  ),
                  for (final payment in payments)
                    _TimelineItem(
                      icon: Icons.payments_outlined,
                      title:
                          '${store.getUser(payment.fromId).name} paid ${AppFormat.money(payment.amount)}',
                      subtitle:
                          '${payment.type.label} · ${payment.receiptNo}${payment.note == null ? '' : ' · ${payment.note}'}',
                      date: payment.paidAt,
                      isLast: payment == payments.last,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (!isSettled) ...[
              SectionHeader(title: 'Who owes what'),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  children: [
                    for (final participantId in current.participantIds)
                      if (participantId != current.payerId)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Avatar(
                                    user: store.getUser(participantId),
                                    size: 38,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(store.getUser(participantId).name),
                                        Text(
                                          'Remaining ${AppFormat.money(store.remainingFor(current.id, participantId))}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Align(
                                alignment: Alignment.center,
                                child: FilledButton.tonal(
                                  onPressed: () => recordPayment(
                                    participantId,
                                    participantId,
                                  ),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(100, 40),
                                  ),
                                  child: const Text('Record payment'),
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () async {
                  final participant = current.participantIds.firstWhere(
                    (id) => id != current.payerId,
                    orElse: () => current.participantIds.first,
                  );
                  final remaining = store.remainingFor(current.id, participant);
                  final confirmed = await showConfirmDialog(
                    context: context,
                    title: 'Settle ${store.getUser(participant).name}?',
                    message:
                        'Record ${AppFormat.money(remaining)} as a full payment. This will be added to the permanent history.',
                    confirmLabel: 'Confirm payment',
                  );
                  if (confirmed) {
                    ref
                        .read(appStoreProvider)
                        .recordPayment(
                          iouId: current.id,
                          fromId: participant,
                          forUserId: participant,
                          amount: remaining,
                          note: 'Settled in full',
                        );
                  }
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Settle this IOU'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final DateTime date;
  final bool isLast;

  const _TimelineItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.date,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.limePale,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: AppColors.forest),
              ),
              if (!isLast)
                Container(width: 2, color: AppColors.lime, height: 40),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.bodyMedium),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                  Text(
                    AppFormat.dateTimeString(date),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: AppColors.sage),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

typedef PaymentInput = ({double amount, String? note});

Future<PaymentInput?> showPaymentSheet({
  required BuildContext context,
  required String payerName,
  required String debtorName,
  required double remaining,
  required String iouNote,
}) {
  final amountController = TextEditingController(
    text: remaining.toStringAsFixed(2),
  );
  final noteController = TextEditingController();

  return showModalBottomSheet<PaymentInput>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.sageDark,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Record a payment',
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              '$debtorName pays $payerName · $iouNote',
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            TextField(
              controller: amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: '₱ ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'Ayan na pre',
              ),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text);
                if (amount == null || amount <= 0) {
                  Navigator.pop(sheetContext);
                  return;
                }
                final confirmed = await showConfirmDialog(
                  context: sheetContext,
                  title: 'Confirm ${AppFormat.money(amount)} payment',
                  message:
                      'After this payment ${AppFormat.money(remaining - amount > 0 ? remaining - amount : 0)} remaining. settled payments cannot be edited or deleted.',
                  confirmLabel: 'Record payment',
                );
                if (confirmed && sheetContext.mounted) {
                  final note = noteController.text.trim();
                  Navigator.pop(sheetContext, (
                    amount: amount,
                    note: note.isEmpty ? null : note,
                  ));
                }
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      );
    },
  );
}
