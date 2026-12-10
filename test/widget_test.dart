import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sagot_mo_muna_pre/core/format.dart';
import 'package:sagot_mo_muna_pre/core/router.dart';
import 'package:sagot_mo_muna_pre/core/theme.dart';
import 'package:sagot_mo_muna_pre/state/providers.dart';
import 'package:sagot_mo_muna_pre/data/models.dart';
import 'package:sagot_mo_muna_pre/services/profile_store.dart';
import 'package:sagot_mo_muna_pre/state/app_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sagot_mo_muna_pre/ui/home/home_screen.dart';
import 'package:sagot_mo_muna_pre/ui/common/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Avatar shows initials', (tester) async {
    const user = AppUser(
      id: 'ced',
      name: 'Ced Gethan',
      username: '@ced',
      avatarColor: 0xFF184830,
      isCurrentUser: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Avatar(user: user)),
      ),
    );

    expect(find.text('CG'), findsOneWidget);
  });

  testWidgets('dashboard switches between owed and owing balances', (
    tester,
  ) async {
    final store = AppStore();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appStoreProvider.overrideWith((ref) => store)],
        child: MaterialApp(theme: AppTheme.light, home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('dashboard-balance-total')))
          .data,
      AppFormat.money(store.totalCurrentUserOwes()),
    );
    await tester.tap(find.text('Owed to you').first);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('dashboard-balance-total')))
          .data,
      AppFormat.money(store.totalOwedToCurrentUser()),
    );

    await tester.tap(find.text('You owe').first);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('dashboard-balance-total')))
          .data,
      AppFormat.money(store.totalCurrentUserOwes()),
    );
  });

  testWidgets('asks for a name once, then opens straight to home',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // First launch: only the name step, no Google/Facebook buttons.
    final firstStore = AppStore(profileStore: ProfileStore(prefs));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appStoreProvider.overrideWith((ref) => firstStore)],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: createRouter(firstStore),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('What should we call you?'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Continue with Facebook'), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'Migo');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(firstStore.isOnboarded, isTrue);
    expect(firstStore.currentUser.name, 'Migo');
    expect(find.text('What should we call you?'), findsNothing);

    // Next launch: the saved name skips onboarding entirely.
    final nextStore = AppStore(profileStore: ProfileStore(prefs));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appStoreProvider.overrideWith((ref) => nextStore)],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: createRouter(nextStore),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(nextStore.isOnboarded, isTrue);
    expect(find.text('What should we call you?'), findsNothing);
  });
}
