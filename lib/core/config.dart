class AppConfig {
  /// While true the app uses the seeded in-memory store instead of Firestore.
  /// Flip to false after replacing firebase_options.dart with real config and
  /// adding google-services.json / provider keys.
  static const bool useMockBackend = true;

  static const String appName = 'Sagot Mo Muna Pre';
  static const String appVersion = '1.0.0';
  static const String timezone = 'Asia/Manila';
  static const int reminderHour = 9;
  static const int reminderMinute = 0;
  static const List<int> defaultReminderIntervals = [0, 1, 3, 7];
}
