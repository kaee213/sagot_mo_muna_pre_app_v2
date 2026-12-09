import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../common/widgets.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late ReminderSettings _settings;
  bool _initialized = false;
  static const _intervals = [1, 3, 7];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _settings = ref.read(appStoreProvider).reminders;
      setState(() => _initialized = true);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _settings.hour, minute: _settings.minute),
    );
    if (picked != null) {
      setState(() {
        _settings = _settings.copyWith(
          hour: picked.hour,
          minute: picked.minute,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(appStoreProvider);
    if (!_initialized) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final time =
        '${_settings.hour.toString().padLeft(2, '0')}:${_settings.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 50),
          children: [
            AppCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Avatar(user: store.currentUser, size: 70),
                  const SizedBox(height: 12),
                  Text(
                    store.currentUser.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(
                    store.currentUser.username,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  StatusPill(
                    label:
                        '${AppConfig.appVersion} · ${store.isLiveBackend ? 'Private Firebase' : 'Mock mode'}',
                  ),
                ],
              ),
            ),
            if (store.persistenceError != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  store.persistenceError!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            ],
            const SizedBox(height: 20),
            SectionHeader(
              title: 'Your shortcuts',
              actionLabel: 'Overdue',
              onAction: () => context.go('/overdue'),
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule),
                    title: const Text('Overdue IOUs'),
                    trailing: Text('${store.overdueIOUS.length} overdue'),
                    onTap: () => context.go('/overdue'),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text('Your circle'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/circle'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Gentle reminders',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.notifications_outlined),
                    title: const Text('All reminders'),
                    subtitle: const Text('Master switch for IOU reminders'),
                    value: _settings.enabled,
                    onChanged: (value) => setState(
                      () => _settings = _settings.copyWith(enabled: value),
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'First reminder',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'On the due date',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Then remind me every',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final days in _intervals)
                              FilterChip(
                                label: Text('$days day${days == 1 ? '' : 's'}'),
                                selected: _settings.intervals.contains(days),
                                onSelected: (selected) {
                                  final next = List<int>.from(
                                    _settings.intervals,
                                  );
                                  if (selected) {
                                    if (!next.contains(0)) next.add(0);
                                    next.add(days);
                                  } else {
                                    next.remove(days);
                                  }
                                  next.sort();
                                  setState(
                                    () => _settings = _settings.copyWith(
                                      intervals: next,
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.access_time),
                    title: const Text('Time of day'),
                    trailing: Text(time),
                    onTap: _pickTime,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'One friend needs less nudging? Open their profile to turn off reminders for just that friend.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                ref.read(appStoreProvider).updateReminderSettings(_settings);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reminder defaults saved.')),
                );
              },
              icon: const Icon(Icons.save_outlined),
              label: const Text('Save defaults'),
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(appStoreProvider).signOut();
                if (context.mounted) context.go('/');
              },
              icon: const Icon(Icons.logout),
              label: Text(store.isLiveBackend ? 'Sign out' : 'Reset profile'),
            ),
          ],
        ),
      ),
    );
  }
}
