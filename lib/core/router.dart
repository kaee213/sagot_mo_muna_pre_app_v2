import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../state/app_store.dart';
import '../ui/friend/add_friend_screen.dart';
import '../ui/friend/circle_screen.dart';
import '../ui/friend/friend_detail_screen.dart';
import '../ui/group/create_group_screen.dart';
import '../ui/group/group_detail_screen.dart';
import '../ui/history/history_screen.dart';
import '../ui/history/payment_receipt_screen.dart';
import '../ui/home/home_screen.dart';
import '../ui/iou/edit_iou_screen.dart';
import '../ui/iou/iou_detail_screen.dart';
import '../ui/iou/new_iou_screen.dart';
import '../ui/onboarding/username_screen.dart';
import '../ui/onboarding/welcome_screen.dart';
import '../ui/settings/overdue_screen.dart';
import '../ui/settings/settings_screen.dart';
import '../ui/shell/app_shell.dart';

GoRouter createRouter(AppStore store) {
  return GoRouter(
    initialLocation: '/',
    refreshListenable: store,
    redirect: (context, state) {
      final signedIn = store.isSignedIn;
      final onboarded = store.isOnboarded;
      final location = state.matchedLocation;

      if (!signedIn && location != '/') return '/';
      if (signedIn && !onboarded && location != '/username') {
        return '/username';
      }
      if (signedIn && onboarded && (location == '/' || location == '/username')) {
        return '/home';
      }
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              Text(state.error.toString()),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/home'),
                child: const Text('Back to home'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/username',
        builder: (context, state) => const UsernameScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) {
          return AppShell(location: state.matchedLocation, child: child);
        },
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/iou/new',
            builder: (context, state) => const NewIOUScreen(),
          ),
          GoRoute(
            path: '/iou/:id/edit',
            builder: (context, state) =>
                EditIOUScreen(iouId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/iou/:id',
            builder: (context, state) =>
                IOUDetailScreen(iouId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/friend/:id',
            builder: (context, state) =>
                FriendDetailScreen(friendId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/circle',
            builder: (context, state) => const CircleScreen(),
          ),
          GoRoute(
            path: '/add-friend',
            builder: (context, state) => const AddFriendScreen(),
          ),
          GoRoute(
            path: '/groups/create',
            builder: (context, state) => const CreateGroupScreen(),
          ),
          GoRoute(
            path: '/groups/:id',
            builder: (context, state) =>
                GroupDetailScreen(circleId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/history',
            builder: (context, state) => const HistoryScreen(),
          ),
          GoRoute(
            path: '/payment/:id',
            builder: (context, state) =>
                PaymentReceiptScreen(paymentId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/overdue',
            builder: (context, state) => const OverdueScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
  );
}
