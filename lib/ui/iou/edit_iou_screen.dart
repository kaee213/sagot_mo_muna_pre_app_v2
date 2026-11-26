import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../common/dialogs.dart';
import '../common/widgets.dart';

class EditIOUScreen extends ConsumerStatefulWidget {
  final String iouId;

  const EditIOUScreen({super.key, required this.iouId});

  @override
  ConsumerState<EditIOUScreen> createState() => _EditIOUScreenState();
}

class _EditIOUScreenState extends ConsumerState<EditIOUScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _noteController;
  late final TextEditingController _amountController;
  late DateTime? _dueDate;
  late bool _remindersEnabled;
  bool _initialized = false;

  @override
  void dispose() {
    _noteController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _initialize(IOU iou) {
    if (_initialized) return;
    _noteController = TextEditingController(text: iou.note);
    _amountController = TextEditingController(
      text: iou.amount.toStringAsFixed(2),
    );
    _dueDate = iou.dueDate;
    _remindersEnabled = iou.remindersEnabled;
    _initialized = true;
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now.add(const Duration(days: 3)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(appStoreProvider);
    IOU? iou;
    for (final item in store.visibleIOUS) {
      if (item.id == widget.iouId) iou = item;
    }
    if (iou == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit IOU')),
        body: const Center(child: Text('This IOU no longer exists.')),
      );
    }
    _initialize(iou);
    final current = iou;

    Future<void> save() async {
      if (!_formKey.currentState!.validate()) return;
      final confirmed = await showConfirmDialog(
        context: context,
        title: 'Save these changes?',
        message:
            'Only IOU details will be updated. The payment history stays exactly as it is.',
        confirmLabel: 'Save changes',
      );
      if (!confirmed) return;

      final amount = double.parse(_amountController.text);
      Map<String, double> splits = Map<String, double>.from(current.splits);
      if (current.splitType == SplitType.equal &&
          current.participantIds.isNotEmpty) {
        final per = double.parse(
          (amount / current.participantIds.length).toStringAsFixed(2),
        );
        splits = {for (final id in current.participantIds) id: per};
      }
      ref.read(appStoreProvider).updateIOU(
            current.copyWith(
              note: _noteController.text,
              amount: amount,
              splits: splits,
              dueDate: _dueDate,
              remindersEnabled: _remindersEnabled,
            ),
          );
      if (context.mounted) context.go('/iou/${widget.iouId}');
    }

    Future<void> delete() async {
      final confirmed = await showConfirmDialog(
        context: context,
        title: 'Delete this IOU?',
        message:
            'Remove the unpaid IOU “${current.note}”. Payment history stays read-only, even after an IOU is settled.',
        confirmLabel: 'Delete IOU',
        destructive: true,
      );
      if (!confirmed) return;
      try {
        ref.read(appStoreProvider).deleteIOU(widget.iouId);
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
        title: const Text('Edit IOU'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: delete,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    child: Row(
                      children: [
                        StatusPill(label: current.status.label),
                        const SizedBox(width: 8),
                        Text(
                          'History stays intact',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixText: '₱ ',
                    ),
                    validator: (value) {
                      final amount = double.tryParse(value ?? '');
                      return amount == null || amount <= 0
                          ? 'Enter a valid amount'
                          : null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'What was it for?',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Add a short note'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.calendar_today_outlined),
                          title: Text(
                            _dueDate == null
                                ? 'No due date'
                                : 'Due ${AppFormat.dateString(_dueDate!)}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: _pickDueDate,
                        ),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: const Icon(Icons.notifications_outlined),
                          title: const Text('Reminders'),
                          value: _remindersEnabled,
                          onChanged: (value) =>
                              setState(() => _remindersEnabled = value),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: save,
                    child: const Text('Review changes'),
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
