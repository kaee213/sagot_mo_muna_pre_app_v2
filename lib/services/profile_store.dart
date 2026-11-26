import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the local profile on the device so the "What should we call you?"
/// step only appears the first time the app is opened.
class ProfileStore {
  ProfileStore(this._prefs);

  static const String _nameKey = 'profile_name';

  final SharedPreferences _prefs;

  String? get name {
    final value = _prefs.getString(_nameKey)?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  Future<void> saveName(String name) => _prefs.setString(_nameKey, name.trim());

  Future<void> clear() => _prefs.remove(_nameKey);
}
