import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'firebase_options.dart';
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

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    // Placeholder config is expected during mock-mode development.
    debugPrint('Firebase not configured yet: $error');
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

  final savedProfile = profileStore;
  runApp(
    ProviderScope(
      overrides: [
        if (savedProfile != null)
          appStoreProvider.overrideWith(
            (ref) => AppStore(profileStore: savedProfile),
          ),
      ],
      child: const SagotApp(),
    ),
  );
}
