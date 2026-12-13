import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static const _kNob = 'nobetciler_v2';
  static const _kKom = 'komekciler_v2';
  static const _kHol = 'holidays_v2';
  static const _kOvN = 'ov_nobetci_v2';
  static const _kOvK = 'ov_komekci_v2';
  static const _kStart = 'start_date_v2';

  Future<List<String>> loadList(String key) async {
    final p = await SharedPreferences.getInstance();
    return p.getStringList(key) ?? [];
  }

  Future<void> saveList(String key, List<String> items) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(key, items);
  }

  Future<List<String>> loadNobetciler() => loadList(_kNob);
  Future<void> saveNobetciler(List<String> v) => saveList(_kNob, v);
  Future<List<String>> loadKomekciler() => loadList(_kKom);
  Future<void> saveKomekciler(List<String> v) => saveList(_kKom, v);

  Future<Set<String>> loadHolidays() async => (await loadList(_kHol)).toSet();
  Future<void> saveHolidays(Set<String> v) => saveList(_kHol, v.toList());

  Future<Map<String, String>> _loadMap(String key) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(key);
    if (raw == null || raw.isEmpty) return {};
    return Map<String, String>.from(jsonDecode(raw));
  }

  Future<void> _saveMap(String key, Map<String, String> m) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(key, jsonEncode(m));
  }

  Future<Map<String, String>> loadNobetciOverrides() => _loadMap(_kOvN);
  Future<void> saveNobetciOverrides(Map<String, String> m) => _saveMap(_kOvN, m);
  Future<Map<String, String>> loadKomekciOverrides() => _loadMap(_kOvK);
  Future<void> saveKomekciOverrides(Map<String, String> m) => _saveMap(_kOvK, m);

  Future<DateTime> loadStartDate() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_kStart);
    return raw != null ? DateTime.parse(raw) : DateTime.now();
  }

  Future<void> saveStartDate(DateTime d) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kStart, d.toIso8601String());
  }
}
