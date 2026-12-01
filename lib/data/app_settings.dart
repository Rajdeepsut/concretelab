import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs);

  static const _themeKey = 'theme_mode';
  static const _batchKey = 'default_batch_volume';
  static const _organisationKey = 'organisation_name';
  static const _preparedByKey = 'prepared_by';
  static const _welcomeKey = 'welcome_seen';

  final SharedPreferences _prefs;

  ThemeMode _themeMode = ThemeMode.system;
  double _defaultBatchVolume = 0.05;
  String _organisationName = '';
  String _preparedBy = '';
  bool _welcomeSeen = false;

  ThemeMode get themeMode => _themeMode;
  double get defaultBatchVolume => _defaultBatchVolume;
  String get organisationName => _organisationName;
  String get preparedBy => _preparedBy;
  bool get welcomeSeen => _welcomeSeen;

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettings._(prefs);
    settings._themeMode = _themeFromName(prefs.getString(_themeKey));
    settings._defaultBatchVolume = prefs.getDouble(_batchKey) ?? 0.05;
    settings._organisationName = prefs.getString(_organisationKey) ?? '';
    settings._preparedBy = prefs.getString(_preparedByKey) ?? '';
    settings._welcomeSeen = prefs.getBool(_welcomeKey) ?? false;
    return settings;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setDefaultBatchVolume(double value) async {
    _defaultBatchVolume = value.clamp(0.001, 10).toDouble();
    notifyListeners();
    await _prefs.setDouble(_batchKey, _defaultBatchVolume);
  }

  Future<void> setOrganisationName(String value) async {
    _organisationName = value.trim();
    notifyListeners();
    await _prefs.setString(_organisationKey, _organisationName);
  }

  Future<void> setPreparedBy(String value) async {
    _preparedBy = value.trim();
    notifyListeners();
    await _prefs.setString(_preparedByKey, _preparedBy);
  }

  Future<void> markWelcomeSeen() async {
    _welcomeSeen = true;
    notifyListeners();
    await _prefs.setBool(_welcomeKey, true);
  }

  static ThemeMode _themeFromName(String? name) => switch (name) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
}
