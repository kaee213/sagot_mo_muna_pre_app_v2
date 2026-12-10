# Sagot Mo Muna Pre — Project Documentation

**App:** Sagot Mo Muna Pre (`sagot_mo_muna_pre`)
**Platform:** Android-first Flutter application (package `com.sagotmomuna.pre`)
**Version:** 1.0.0+1
**Summary:** A "pares-on utang tracker" for informal IOUs between friends — log shared expenses, see running balances, simplify group debts, and keep an immutable payment history.

---

## A. Technology Stack

### 1. Frontend Framework and Language
- **Framework:** Flutter **3.50.1** (stable channel)
- **Language:** Dart **3.14.0**
- **Target platform:** Android-first (minSdk **24**, compileSdk **36**, targetSdk from the Flutter SDK); the project also contains the default platform folders, but the UI and features are designed for Android.
- **Rendering/architecture:** Widget-based declarative UI, single codebase, portrait-locked on mobile (`SystemChrome.setPreferredOrientations`).

### 2. UI Library and Fonts
- **UI library:** **Material 3** through the `material_ui` package (**1.11.1**). Screens import `package:material_ui/material_ui.dart` and the theme sets `useMaterial3: true`.
- **Design system:** Custom theme in `lib/core/theme.dart`:
  - Forest green `#184830` (primary), lime `#D8F0A8` (accent), warm off-white `#F8F7F2` (canvas), ink `#181818` (text), plus muted/sage/danger/warning tones.
  - Rounded cards (20 px), rounded inputs/buttons (16 px), custom chip/switch/bottom-nav styling.
- **Fonts:** The app uses the platform default sans-serif — **Roboto on Android** — with no custom font files declared in `pubspec.yaml`; **Material Icons** are enabled via `uses-material-design: true`. Typography is defined in `AppTheme.light.textTheme` (weights 700–800, tight letter-spacing for headings).

### 3. Backend and Database
- **Current mode:** The app runs in **mock mode**. `AppConfig.useMockBackend = true` (`lib/core/config.dart`) makes the app use seeded, in-memory data from `lib/data/seed.dart` instead of a live backend, so every flow works before Firebase is configured.
- **Firebase (scaffolded):**
  - `firebase_core` **5.2.0**, `cloud_firestore` **7.2.0**, `firebase_storage` **14.1.0** (Firebase Storage is included as a dependency but is not yet used by the app).
  - `main.dart` calls `Firebase.initializeApp(...)` with `lib/firebase_options.dart`, currently containing **placeholder** credentials.
  - `lib/data/firestore_repository.dart` already defines the schema and JSON mapping for the collections: `users`, `ious`, `payments`, `circles`, `activity`. Payments are written with `immutable: true`.
  - Switching to a real backend requires running `flutterfire configure`, adding `google-services.json`, and setting `useMockBackend = false`.
- **Local persistence:** `shared_preferences` **2.5.6**. `lib/services/profile_store.dart` stores the user's display name under the key `profile_name` so onboarding only appears on first launch.
- **No SQL/relational database** is used; the data model is document-oriented (Firestore) with an in-memory repository for the demo.

### 4. Authentication
- **Current implementation:** **Name-only local onboarding.** On first launch, `NameScreen` asks "What should we call you?", saves the name locally with `shared_preferences`, and starts the session as the seeded current user (`SeedData.me`). Subsequent launches skip onboarding because `AppStore._restoreProfile()` reads the saved name.
- **Prepared but unused:** `lib/services/auth_service.dart` defines an `AuthService` contract with:
  - `MockAuthService` (offline demo), and
  - `FirebaseAuthService` using **Firebase Auth 7.1.0**, **Google Sign-In 7.2.0**, and **Facebook Auth 7.3.3**.
  - Google/Facebook provider packages and the Firebase Auth service are installed, but the current UI does not expose sign-in buttons; authentication will be enabled once real Firebase provider keys are configured.

### 5. Hosting
- **Application hosting:** Not deployed. The app runs locally on an Android emulator/device via `flutter run`, and a debug APK is produced at `build/app/outputs/flutter-apk/app-debug.apk` (release builds are currently signed with the debug key, so production signing is not set up).
- **Backend hosting:** No live backend or Firebase Hosting is configured yet; Firebase is scaffolded in mock mode.
- **Source hosting:** Private GitHub repository `kaee213/sagot_mo_muna_pre_app_v2` (branch `main`).

---

## B. Application Structure

### 1. How the Codebase Is Organized
The project follows a layered, MVVM-style structure under `lib/`:

| Layer | Location | Responsibility |
|---|---|---|
| Entry point / bootstrap | `lib/main.dart` | Initializes Flutter bindings, Firebase (tolerating placeholder config), local notifications, and `SharedPreferences`; injects the profile store through `ProviderScope` overrides. |
| App root | `lib/app.dart` | Builds `MaterialApp.router` with the custom theme and `go_router` configuration. |
| Core | `lib/core/` | `config.dart` (mock-mode flag, app name/version, timezone, reminder defaults), `theme.dart` (colors, typography, component themes), `router.dart` (routes + onboarding redirect), `format.dart` (currency/date formatting). |
| Data / models | `lib/data/` | `models.dart` (`AppUser`, `IOU`, `Payment`, `CircleModel`, `FriendRequest`, `ActivityItem`, `ReminderSettings`, `Transfer`, enums), `seed.dart` (mock users/IOUs/payments/circles/activity), `firestore_repository.dart` (Firestore schema + JSON mapping). |
| Services | `lib/services/` | `balance_service.dart` (net balances, remaining amounts, debt simplification), `notification_service.dart` (local reminders), `profile_store.dart` (local name persistence), `auth_service.dart` (mock/Firebase auth contracts). |
| State (view models) | `lib/state/` | `app_store.dart` — a `ChangeNotifier` that owns the in-memory users, IOUs, payments, circles, requests, activity, reminder settings, and onboarding state; exposes read helpers and mutation methods. `providers.dart` exposes it as a Riverpod `ChangeNotifierProvider`. |
| UI (views) | `lib/ui/` | Feature-grouped screens: `onboarding/`, `shell/`, `home/`, `iou/`, `friend/`, `group/`, `history/`, `settings/`, plus shared `common/widgets.dart` and `common/dialogs.dart`. |

**State management / data flow**
1. `main.dart` initializes services and overrides `appStoreProvider` with an `AppStore` that has a `ProfileStore`.
2. `AppStore` seeds its lists from `SeedData` and restores the saved profile.
3. Screens are `ConsumerWidget`/`ConsumerStatefulWidget`s that `ref.watch(appStoreProvider)` and call mutation methods such as `createIOU`, `recordPayment`, `applySimplifiedPlan`, etc.
4. Record-changing mutations (IOU create/edit/delete, payment recording, settlement application, and circle creation) update the in-memory lists, append an `ActivityItem`, schedule/cancel notifications, and call `notifyListeners()`. Preference toggles, friend-request creation, onboarding, and sign-out call `notifyListeners()` without adding an activity entry. `go_router` is refreshed through `refreshListenable: store`.

**Routing**
- `go_router` **18.1.4**, `createRouter(AppStore store)` in `lib/core/router.dart`.
- Redirect logic: not onboarded → `/` (name screen); onboarded at `/` → `/home`.
- A `ShellRoute` wraps the main tabs in `AppShell` (bottom navigation: Home, Circle, History, Profile), with a floating "New IOU" action on Home.
- Routes include `/home`, `/iou/new`, `/iou/:id`, `/iou/:id/edit`, `/friend/:id`, `/circle`, `/add-friend`, `/groups/create`, `/groups/:id`, `/history`, `/payment/:id`, `/overdue`, and `/settings`.

### 2. How the Four Core Features Are Implemented

#### Feature 1 — Quick IOU logging with equal or custom splits
- **Screen:** `lib/ui/iou/new_iou_screen.dart` (`NewIOUScreen`).
- **Form inputs:** amount, note ("What was it for?"), payer dropdown (you or a friend), participant chips, split type (`SegmentedButton<SplitType>`), optional due date (`showDatePicker`), and a reminders switch.
- **Equal split:** `_computedSplits()` divides the amount by the number of participants, rounds to 2 decimals, and assigns the rounding remainder to the last participant so the sum always matches the IOU total.
- **Custom split:** per-person `TextFormField`s; `_save()` validates that the custom splits add up to the IOU amount (tolerance ₱0.01) before saving.
- **Persistence:** `AppStore.createIOU(...)` creates an `IOU` with a UUID-based id, the computed `splits` map, `SplitType`, due date, and `remindersEnabled`; it appends an `ActivityItem`, schedules a local reminder, and notifies listeners.
- **Related screens:** `edit_iou_screen.dart` reuses the same model; `iou_detail_screen.dart` renders the saved IOU, its timeline, and the settlement actions.

#### Feature 2 — Running balances per friend and per group
- **Domain logic:** `lib/services/balance_service.dart`.
  - `netBalances(ious, payments, memberIds)` iterates open IOUs, takes each participant's share from `iou.splits`, subtracts payments that count toward that participant, and adds the remaining amount to the payer (positive = owed money) and subtracts it from the participant (negative = owes money).
  - `remainingFor` / `paidFor` / `totalRemaining` compute per-person and per-IOU outstanding amounts, used by the settlement UI.
- **Store helpers:** `AppStore.balanceWith(friendId)`, `balancesForCircle(circleId)`, `overallNetBalance()`, `remainingFor`, and `totalRemainingForIOU` expose those calculations to the UI.
- **UI:** `BigBalanceCard` on the home screen shows the overall net position; `FriendDetailScreen` shows "Owes you / You owe" with the friend's net balance and their open IOUs; `GroupDetailScreen` lists running balances for every circle member.

#### Feature 3 — Debt simplification with immutable settlement payments
- **Algorithm:** `BalanceService.simplify(netBalances)` is a greedy min-cash-flow algorithm: it separates debtors (negative net) and creditors (positive net), sorts both, and repeatedly matches the largest debtor with the largest creditor. This produces at most *n − 1* transfers for *n* people.
- **Preview UI:** `lib/ui/group/group_detail_screen.dart` (`GroupDetailScreen`) shows the suggested transfers ("Fewer transfers. Same balance.") with from/to avatars and amounts, plus an **Apply simplified plan** button.
- **Applying the plan:** `AppStore.applySimplifiedPlan({circleId})`:
  - Finds open IOUs that connect each transfer's debtor and creditor and records settlement `Payment`s against them (type `PaymentType.settlement`, note "Simplified settlement").
  - If existing direct IOUs do not fully cover the net transfer (including when two people have no direct IOU), it creates a synthetic settlement `IOU` so the payment still has an immutable home in history.
  - Marks fully covered IOUs as `IOUStatus.settledBySimplification`, cancels their notifications, and appends a `settlementApplied` activity entry.
- **Immutability:** the resulting payments are ordinary append-only `Payment` records (with receipt numbers) and are never edited or deleted by the app.

#### Feature 4 — Partial/full settlement with receipts and append-only history
- **Screen:** `lib/ui/iou/iou_detail_screen.dart` (`IOUDetailScreen`).
  - Shows the remaining amount, status pill, due date, reminder toggle, a chronological timeline ("The story so far"), and a "Who owes what" list with a **Record payment** button per participant.
  - **Record payment** opens `showPaymentSheet(...)` (a bottom sheet) with the amount pre-filled to the remaining balance and an optional note; a confirmation dialog shows the post-payment remaining amount.
  - **Settle this IOU** records the full remaining amount in one confirmation step.
- **Store logic:** `AppStore.recordPayment(...)`:
  - Validates that the amount is > 0 and not greater than the remaining balance.
  - Creates a `Payment` with a UUID id, `fromId`, `toId` (the payer), `forUserId`, amount, timestamp, optional note, and a receipt number (`SK-C…`).
  - Appends the payment to the append-only `_payments` list and an `ActivityItem` to `_activity`.
  - If the IOU's total remaining reaches zero, marks it `IOUStatus.settled` and cancels reminders; otherwise re-schedules reminders.
  - Payments are never mutated or removed; deleting an IOU with existing payments is explicitly blocked in `deleteIOU`.
- **History UI:** `lib/ui/history/history_screen.dart` has **Payments** and **Activity** tabs (payments sorted newest-first). Tapping a payment opens `payment_receipt_screen.dart`, a read-only receipt showing the amount, payer/payee, receipt number, IOU, date, type, note, and an "Immutable by design" explanation. The history is therefore a permanent, shared record.

### 3. Supporting Features (implemented in the same structure)
- **Local due-date reminders:** `lib/services/notification_service.dart` uses `flutter_local_notifications` **22.3.3** + `timezone` **0.11.2**. By default it schedules exact alarms at **9:00 AM Asia/Manila** (adjustable in `SettingsScreen`) on the due date and at +1, +3, and +7 days (`AppConfig.defaultReminderIntervals = [0, 1, 3, 7]`), with per-IOU toggles (`toggleIOUReminders`) and per-friend toggles (`setFriendReminders`). Reminder settings are held in memory and reset on app restart.
- **Circles, friends, and groups:** `CircleScreen` (search + friend list + group list), `AddFriendScreen` (`addFriendByUsername`), `CreateGroupScreen` (`createCircle`), `GroupDetailScreen`, and `FriendDetailScreen`. The mock store also models `FriendRequest`s and circle membership.
- **Overdue tracking:** `IOU.isOverdue`, `AppStore.overdueIOUS`, and `OverdueScreen` highlight IOUs past their due date; the app-shell Profile tab shows an overdue badge.
- **Edit/delete flows:** `EditIOUScreen` updates an IOU and re-schedules reminders; `deleteIOU` performs a soft delete (status `deleted`), refuses when payments exist, and keeps payment history intact.
- **Testing:** `test/balance_service_test.dart`, `test/app_store_test.dart`, and `test/widget_test.dart` cover balance math, debt simplification, payment recording, and the onboarding flow (`flutter test` → 7 passing tests).

---

## Quick Reference — Key Versions
| Package | Version |
|---|---|
| Flutter / Dart | 3.50.1 / 3.14.0 |
| material_ui | 1.11.1 |
| flutter_riverpod | 3.5.0 |
| go_router | 18.1.4 |
| shared_preferences | 2.5.6 |
| firebase_core | 5.2.0 |
| cloud_firestore | 7.2.0 |
| firebase_auth | 7.1.0 |
| firebase_storage | 14.1.0 |
| google_sign_in | 7.2.0 |
| flutter_facebook_auth | 7.3.3 |
| flutter_local_notifications | 22.3.3 |
| timezone | 0.11.2 |
| intl | ^0.20.3 |
| uuid | ^4.6.0 |
| equatable | ^3.0.0 |
| collection | ^1.19.1 |
