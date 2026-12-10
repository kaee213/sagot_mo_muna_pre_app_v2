class AppConfig {
  /// Build the demo with `--dart-define=USE_MOCK_BACKEND=true`.
  static const bool useMockBackend = bool.fromEnvironment(
    'USE_MOCK_BACKEND',
    defaultValue: false,
  );

  static const String appName = 'Sagot Mo Muna Pre';
  static const String appVersion = '1.0.0';
  static const String timezone = 'Asia/Manila';
  static const int reminderHour = 9;
  static const int reminderMinute = 0;
  static const List<int> defaultReminderIntervals = [0, 1, 3, 7];
}
