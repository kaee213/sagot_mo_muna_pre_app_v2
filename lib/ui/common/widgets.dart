import 'package:material_ui/material_ui.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../data/models.dart';

class Avatar extends StatelessWidget {
  final AppUser user;
  final double size;

  const Avatar({super.key, required this.user, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final color = Color(user.avatarColor);
    final textColor = color.computeLuminance() > 0.45
        ? AppColors.forest
        : Colors.white;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      alignment: Alignment.center,
      child: Text(
        AppFormat.initials(user.name),
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.36,
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE4E9E2)),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return GestureDetector(onTap: onTap, child: card);
  }
}

class StatusPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;

  const StatusPill({
    super.key,
    required this.label,
    this.color = AppColors.lime,
    this.textColor = AppColors.forest,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.limePale,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.forest, size: 26),
          ),
          const SizedBox(height: 14),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const InfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.sage),
        const SizedBox(width: 10),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const Spacer(),
        Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class BigBalanceCard extends StatelessWidget {
  final double youOwe;
  final double owedToYou;
  final bool showingYouOwe;
  final ValueChanged<bool> onViewChanged;

  const BigBalanceCard({
    super.key,
    required this.youOwe,
    required this.owedToYou,
    required this.showingYouOwe,
    required this.onViewChanged,
  });

  @override
  Widget build(BuildContext context) {
    final amount = showingYouOwe ? youOwe : owedToYou;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'OUTSTANDING',
            style: TextStyle(
              color: AppColors.lime,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _BalanceChoice(
                  label: 'You owe',
                  selected: showingYouOwe,
                  onTap: () => onViewChanged(true),
                ),
                _BalanceChoice(
                  label: 'Owed to you',
                  selected: !showingYouOwe,
                  onTap: () => onViewChanged(false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            key: const ValueKey('dashboard-balance-total'),
            AppFormat.money(amount),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            showingYouOwe
                ? 'Your remaining share across open IOUs.'
                : 'The remaining amount friends owe you.',
            style: const TextStyle(color: Color(0xFFD8E8DC), fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _BalanceChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BalanceChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
            decoration: BoxDecoration(
              color: selected ? AppColors.lime : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? AppColors.forest : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class IOUTile extends StatelessWidget {
  final IOU iou;
  final AppUser person;
  final double remaining;
  final VoidCallback onTap;

  const IOUTile({
    super.key,
    required this.iou,
    required this.person,
    required this.remaining,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Avatar(user: person, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  iou.note,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  iou.isOverdue
                      ? AppFormat.overdueLabel(iou.dueDate!)
                      : iou.dueDate == null
                          ? 'No due date'
                          : 'Due ${AppFormat.dateString(iou.dueDate!)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: iou.isOverdue ? AppColors.danger : null,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppFormat.money(remaining),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.forest,
                    ),
              ),
              const SizedBox(height: 4),
              if (iou.isOverdue)
                const StatusPill(
                  label: 'Overdue',
                  color: Color(0xFFF8DDD7),
                  textColor: AppColors.danger,
                )
              else
                const StatusPill(label: 'Open'),
            ],
          ),
        ],
      ),
    );
  }
}
