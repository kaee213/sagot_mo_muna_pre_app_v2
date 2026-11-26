import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../common/widgets.dart';

class PaymentReceiptScreen extends ConsumerWidget {
  final String paymentId;

  const PaymentReceiptScreen({super.key, required this.paymentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(appStoreProvider);
    PaymentModel? payment;
    for (final item in store.payments) {
      if (item.id == paymentId) payment = item;
    }

    if (payment == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Payment record')),
        body: const Center(child: Text('Payment record not found.')),
      );
    }

    IOUModel? iou;
    for (final item in store.ious) {
      if (item.id == payment.iouId) iou = item;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment record'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Icon(Icons.lock_outline, color: AppColors.sage),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.forest,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusPill(
                    label: 'Locked payment',
                    color: AppColors.lime,
                  ),
                  const SizedBox(height: 18),
                  Text(
                    AppFormat.money(payment.amount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${store.getUser(payment.fromId).name} paid ${store.getUser(payment.toId).name}',
                    style: const TextStyle(color: Color(0xFFD7E5DA)),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    payment.receiptNo,
                    style: const TextStyle(
                      color: AppColors.lime,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              child: Column(
                children: [
                  InfoRow(
                    icon: Icons.receipt_long_outlined,
                    label: 'IOU',
                    value: iou?.note ?? 'Removed IOU',
                  ),
                  const SizedBox(height: 12),
                  InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Paid on',
                    value: AppFormat.dateTimeString(payment.paidAt),
                  ),
                  const SizedBox(height: 12),
                  InfoRow(
                    icon: Icons.category_outlined,
                    label: 'Type',
                    value: payment.type.label,
                  ),
                  const SizedBox(height: 12),
                  InfoRow(
                    icon: Icons.note_outlined,
                    label: 'Note',
                    value: payment.note ?? '—',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (iou != null)
              AppCard(
                color: const Color(0xFFF0F0D8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.lock, color: AppColors.forest),
                        const SizedBox(width: 10),
                        Text(
                          'Immutable by design',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'The original IOU was ${AppFormat.money(iou.amount)}. A shared record stays shared. Settled payments cannot be edited or deleted, so both people can always trust the same record.',
                      style: TextStyle(
                        color: AppColors.forest,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => context.go('/history'),
              icon: const Icon(Icons.history),
              label: const Text('View full history & IOU activity'),
            ),
          ],
        ),
      ),
    );
  }
}

// Local aliases keep this screen readable while using the shared models.
typedef PaymentModel = Payment;
typedef IOUModel = IOU;
