import 'package:flutter/foundation.dart';
import '../../data/services/settings_service.dart';

class AppProvider extends ChangeNotifier {
  final SettingsService _settingsService;

  String? _serverUrl;
  bool _continuousMode = false;

  AppProvider(this._settingsService) {
    _load();
  }

  String? get serverUrl => _serverUrl;
  bool get continuousMode => _continuousMode;

  void _load() {
    _serverUrl = _settingsService.getServerUrl();
    _continuousMode = _settingsService.getContinuousMode();
    notifyListeners();
  }

  Future<void> setServerUrl(String url) async {
    _serverUrl = url;
    await _settingsService.setServerUrl(url);
    notifyListeners();
  }

  Future<void> setContinuousMode(bool enabled) async {
    _continuousMode = enabled;
    await _settingsService.setContinuousMode(enabled);
    notifyListeners();
  }
}
