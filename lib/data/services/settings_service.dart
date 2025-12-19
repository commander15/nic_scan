import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String _keyServerUrl = 'server_url';
  static const String _keyContinuousMode = 'continuous_mode';

  final SharedPreferences _prefs;

  SettingsService(this._prefs);

  String? getServerUrl() {
    return _prefs.getString(_keyServerUrl);
  }

  Future<void> setServerUrl(String url) async {
    await _prefs.setString(_keyServerUrl, url);
  }

  bool getContinuousMode() {
    return _prefs.getBool(_keyContinuousMode) ?? false;
  }

  Future<void> setContinuousMode(bool enabled) async {
    await _prefs.setBool(_keyContinuousMode, enabled);
  }

  Future<void> reset() async {
    await _prefs.remove(_keyServerUrl);
    await _prefs.remove(_keyContinuousMode);
  }
}
