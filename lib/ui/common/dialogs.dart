import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

Future<bool> showConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Keep editing',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final cancelButton = OutlinedButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text(cancelLabel),
      );
      final confirmButton = FilledButton(
        style: destructive
            ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
            : null,
        onPressed: () => Navigator.pop(context, true),
        child: Text(confirmLabel),
      );
      final isNarrow = MediaQuery.of(context).size.width < 440;

      return AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: Text(title, style: Theme.of(context).textTheme.titleLarge),
        content: Text(message, style: Theme.of(context).textTheme.bodyMedium),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        actions: [
          if (isNarrow)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                cancelButton,
                const SizedBox(height: 8),
                confirmButton,
              ],
            )
          else
            Row(
              children: [
                Expanded(child: cancelButton),
                const SizedBox(width: 10),
                Expanded(child: confirmButton),
              ],
            ),
        ],
      );
    },
  );
  return result ?? false;
}

Future<void> showInfoDialog({
  required BuildContext context,
  required String title,
  required String message,
  String buttonLabel = 'Got it',
}) {
  return showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        title: Text(title, style: Theme.of(context).textTheme.titleLarge),
        content: Text(message, style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(buttonLabel),
          ),
        ],
      );
    },
  );
}
