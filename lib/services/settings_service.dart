import 'package:shared_preferences/shared_preferences.dart';

class SettingsService {
  static const String keyWilayas = 'wilayas';
  static const String keyDairas = 'dairas';
  static const String keyCommunes = 'communes';
  static const String keySubdivisionnaires = 'subdivisionnaires';

  static Future<List<String>> getWilayas() async => _getList(keyWilayas, ["CHLEF", "MEDEA"]);
  static Future<List<String>> getDairas() async => _getList(keyDairas, ["CHLEF", "TABLAT"]);
  static Future<List<String>> getCommunes() async => _getList(keyCommunes, ["Deux bassins", "Ouled Fares"]);
  static Future<List<String>> getSubdivisionnaires() async => _getList(keySubdivisionnaires, ["AMRANI AHMED"]);

  static Future<void> addWilaya(String val) async => _addToList(keyWilayas, val);
  static Future<void> addDaira(String val) async => _addToList(keyDairas, val);
  static Future<void> addCommune(String val) async => _addToList(keyCommunes, val);
  static Future<void> addSubdivisionnaire(String val) async => _addToList(keySubdivisionnaires, val);

  static Future<void> removeWilaya(String val) async => _removeFromList(keyWilayas, val);
  static Future<void> removeDaira(String val) async => _removeFromList(keyDairas, val);
  static Future<void> removeCommune(String val) async => _removeFromList(keyCommunes, val);
  static Future<void> removeSubdivisionnaire(String val) async => _removeFromList(keySubdivisionnaires, val);

  static Future<List<String>> _getList(String key, List<String> defaultValue) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? defaultValue;
  }

  static Future<void> _addToList(String key, String value) async {
    if (value.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(key) ?? [];
    if (!list.contains(value.trim())) {
      list.add(value.trim());
      await prefs.setStringList(key, list);
    }
  }

  static Future<void> _removeFromList(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(key) ?? [];
    list.remove(value);
    await prefs.setStringList(key, list);
  }
}