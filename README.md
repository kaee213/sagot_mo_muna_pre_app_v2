# Sagot Mo Muna Pre

Android-first Flutter app for tracking informal IOUs between friends. The UI is
built from the supplied mockups: forest green `#184830`, lime `#D8F0A8`,
warm off-white `#F8F7F2`, and ink `#181818`.

## Run

```bash
flutter pub get
flutter run
```

The app starts in **mock mode** with seeded users, IOUs, payments, circles, and
activity, so every flow works before Firebase is configured.

## Features

- Quick IOU logging with equal/custom splits, payer selection, due date, and reminders
- Running balances per friend and group
- Debt simplification with an "Apply simplified plan" action that records immutable settlement payments
- Partial/full settlement with receipts and an append-only history
- Local due-date reminders on the due date and 1/3/7 days after at 9:00 AM (Asia/Manila)
- Per-IOU and per-friend reminder controls
- Circle, add-friend request, group creation, overdue, edit/delete confirmation flows

## Firebase setup (when ready)

1. Create a Firebase project and an Android app with package `com.sagotmomuna.pre`.
2. Download `google-services.json` into `android/app/`.
3. Add your SHA-1 fingerprint in Firebase Console.
4. Enable Authentication providers: Google and Facebook.
5. Enable Cloud Firestore and Storage.
6. Run `flutterfire configure` to regenerate `lib/firebase_options.dart`.
7. Set `AppConfig.useMockBackend` to `false` in `lib/core/config.dart`.
   The Android build uses core library desugaring for `flutter_local_notifications`;
   `minSdk` is 24.
8. Add provider keys:
   - Facebook App ID / client token in `android/app/src/main/res/values/strings.xml`
   - Google web client ID if required by your setup
9. Deploy Firestore security rules that keep `payments` append-only.

`FirestoreRepository` in `lib/data/firestore_repository.dart` already contains
the collection schema and JSON mapping.

## Tests

```bash
flutter analyze
flutter test
```
