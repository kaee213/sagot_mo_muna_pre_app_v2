import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw StateError(
    'Firebase is not configured. Run flutterfire configure for this project '
    'before starting the app in Firebase mode.',
  );
}
