import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config.dart';
import 'data/firestore_repository.dart';
import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/profile_store.dart';
import 'state/app_store.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  if (AppConfig.useMockBackend) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (error) {
      debugPrint('Firebase not configured for mock mode: $error');
    }
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }

  try {
    await NotificationService.instance.initialize();
  } catch (error) {
    debugPrint('Notification init skipped: $error');
  }

  ProfileStore? profileStore;
  try {
    profileStore = ProfileStore(await SharedPreferences.getInstance());
  } catch (error) {
    debugPrint('Local profile storage unavailable: $error');
  }

  final appStore = AppConfig.useMockBackend
      ? AppStore(profileStore: profileStore)
      : AppStore(
          authService: FirebaseAuthService(),
          firestoreRepository: FirestoreRepository(),
          useSeedData: false,
        );
  if (!AppConfig.useMockBackend) {
    final user = await FirebaseAuth.instance.authStateChanges().first;
    if (user != null) {
      await appStore.initializeUser(
        AuthResult(
          uid: user.uid,
          displayName: user.displayName ?? '',
          email: user.email ?? '',
          provider: 'google',
        ),
      );
    }
  }

  runApp(
    ProviderScope(
      overrides: [appStoreProvider.overrideWith((ref) => appStore)],
      child: const SagotApp(),
    ),
  );
}
