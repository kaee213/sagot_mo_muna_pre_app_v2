import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/providers.dart';
import '../common/widgets.dart';

class CreateGroupScreen extends ConsumerStatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  ConsumerState<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends ConsumerState<CreateGroupScreen> {
  final _nameController = TextEditingController();
  String _icon = '🍻';
  late List<String> _members;
  bool _initialized = false;

  static const _icons = ['🍻', '🏕️', '🍜', '🎮', '📚', '🛵'];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _initialize(String me) {
    if (_initialized) return;
    _members = [me];
    _initialized = true;
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(appStoreProvider);
    final me = store.currentUser.id;
    _initialize(me);

    return Scaffold(
      appBar: AppBar(title: const Text('Create group')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
          children: [
            const Text(
              'Group name',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                hintText: 'Weekend barkada',
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Pick an icon',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              children: [
                for (final icon in _icons)
                  ChoiceChip(
                    label: Text(icon, style: const TextStyle(fontSize: 20)),
                    selected: _icon == icon,
                    onSelected: (_) => setState(() => _icon = icon),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Add members',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Avatar(user: store.currentUser, size: 38),
                      const SizedBox(width: 10),
                      Expanded(child: Text('${store.currentUser.name} (you)')),
                      const StatusPill(label: 'Owner'),
                    ],
                  ),
                  const Divider(height: 20),
                  for (final friend in store.friends)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: Avatar(user: friend, size: 38),
                      title: Text(friend.name),
                      subtitle: Text(friend.username),
                      value: _members.contains(friend.id),
                      onChanged: (value) {
                        setState(() {
                          if (value == true) {
                            _members.add(friend.id);
                          } else {
                            _members.remove(friend.id);
                          }
                        });
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () {
                final id = ref.read(appStoreProvider).createCircle(
                      name: _nameController.text,
                      icon: _icon,
                      memberIds: _members,
                    );
                if (mounted) context.go('/groups/$id');
              },
              child: Text('Create group · ${_members.length} members'),
            ),
          ],
        ),
      ),
    );
  }
}
