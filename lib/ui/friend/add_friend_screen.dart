import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../common/widgets.dart';

class AddFriendScreen extends ConsumerStatefulWidget {
  const AddFriendScreen({super.key});

  @override
  ConsumerState<AddFriendScreen> createState() => _AddFriendScreenState();
}

class _AddFriendScreenState extends ConsumerState<AddFriendScreen> {
  final _controller = TextEditingController();
  String? _sentUsername;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sendRequest() {
    final username = _controller.text.trim();
    if (username.isEmpty) return;
    final result = ref.read(appStoreProvider).addFriendByUsername(username);
    if (result == null) {
      setState(() => _error = 'No friend found with that username.');
      return;
    }
    setState(() {
      _sentUsername = ref.read(appStoreProvider).isLiveBackend
          ? username.replaceFirst(RegExp(r'^@'), '')
          : username.startsWith('@')
          ? username
          : '@$username';
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(appStoreProvider);
    final liveBackend = store.isLiveBackend;
    if (_sentUsername != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Request sent')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: AppColors.lime,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: AppColors.forest,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  ref.read(appStoreProvider).isLiveBackend
                      ? 'Added $_sentUsername to your private contacts.'
                      : 'Your invite is on its way to $_sentUsername.',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  ref.read(appStoreProvider).isLiveBackend
                      ? 'This contact is a private label in your account. They do not need an account to track an IOU.'
                      : 'What happens next? They will appear in your circle after accepting. No IOUs or balances have changed.',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () => context.go('/circle'),
                  child: const Text('Back to your circle'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final query = _controller.text.replaceFirst('@', '').toLowerCase();
    final matches = query.isEmpty
        ? <AppUser>[]
        : ref
              .watch(appStoreProvider)
              .friends
              .where(
                (user) => user.username
                    .replaceFirst('@', '')
                    .toLowerCase()
                    .contains(query),
              )
              .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Add a friend')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Who's joining your circle?",
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                liveBackend
                    ? 'Add a private contact name to use in your IOUs.'
                    : 'A little hello goes a long way.',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _controller,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: liveBackend ? 'Contact name' : 'Username',
                  hintText: liveBackend ? 'e.g. Nico' : '@nico',
                  prefixIcon: Icon(
                    liveBackend ? Icons.person_outline : Icons.alternate_email,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
              ],
              const SizedBox(height: 16),
              if (matches.isNotEmpty)
                AppCard(
                  child: Column(
                    children: [
                      for (final user in matches)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Avatar(user: user),
                          title: Text(user.name),
                          subtitle: Text(user.username),
                          trailing: TextButton(
                            onPressed: _sendRequest,
                            child: const Text('Send request'),
                          ),
                        ),
                    ],
                  ),
                ),
              const Spacer(),
              FilledButton(
                onPressed: _controller.text.trim().isEmpty
                    ? null
                    : _sendRequest,
                child: Text(
                  liveBackend ? 'Add private contact' : 'Send friend request',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
