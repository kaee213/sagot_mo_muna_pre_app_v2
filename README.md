# Sagot Mo Muna Pre

Flutter app for privately tracking informal IOUs and contacts. The UI is built
from the supplied mockups: forest green `#184830`, lime `#D8F0A8`, warm
off-white `#F8F7F2`, and ink `#181818`.

## Run with Firebase

```bash
flutter pub get
flutter run -d chrome
```

Configure Firebase as described below first. Normal builds use Google
Authentication and save each account's private app data in Firestore.

To run the seeded demo instead:

```bash
flutter run -d chrome --dart-define=USE_MOCK_BACKEND=true
```

## Features

- Quick IOU logging with equal/custom splits, payer selection, due date, and reminders
- Running balances per friend and group
- Debt simplification with an "Apply simplified plan" action that records immutable settlement payments
- Partial/full settlement with receipts and an append-only history
- Local due-date reminders on the due date and 1/3/7 days after at 9:00 AM (Asia/Manila)
- Per-IOU and per-friend reminder controls
- Circle, add-friend request, group creation, overdue, edit/delete confirmation flows

## Configure and deploy to Firebase

The app uses Google sign-in and stores all of one account's contacts, IOUs,
payments, circles, activity, and reminder settings privately under that
account's Firestore user path. Contacts are private labels; IOUs are **not
shared** with other accounts.

1. In [Firebase Console](https://console.firebase.google.com/), open project
   `sagotmomunaprev2` (or use your own project). Add a **Web app** if you have
   not already.
2. In **Authentication → Sign-in method**, enable **Google**. In
   **Authentication → Settings → Authorized domains**, ensure your Hosting
   domain is listed.
3. In **Firestore Database**, create a database. Choose the location carefully;
   it cannot be changed later.
4. The repository is linked to Firebase project `sagotmomunaprev2` in
   `.firebaserc`. Install and sign in to the Firebase CLI:

   ```powershell
   npm install -g firebase-tools
   firebase login
   ```

5. Install FlutterFire CLI and make it available in this PowerShell window:

   ```powershell
   dart pub global activate flutterfire_cli
   $env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"
   ```

6. From the project folder, generate the real web Firebase config:

   ```powershell
   flutterfire configure --project=sagotmomunaprev2 --platforms=web
   ```

   This generates the project-specific client configuration in
   `lib/firebase_options.dart`. If the project cannot be found, verify its ID
   and that the signed-in Google account has access. Do not substitute guessed
   values or service-account credentials.
7. Build in live mode and deploy both the site and its owner-only Firestore
   rules:

   ```powershell
   flutter pub get
   flutter build web --release
   firebase deploy --only hosting,firestore:rules
   ```

Firebase prints the live `https://sagotmomunaprev2.web.app` URL after
deployment. The Hosting config rewrites app routes to `index.html`, so direct
links and refreshes work.

For mock demo mode, build with
`--dart-define=USE_MOCK_BACKEND=true`; normal builds default to Firebase mode.

## Tests

```bash
flutter analyze
flutter test
```
