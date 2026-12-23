import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  LocalStorageService({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<Map<String, dynamic>?> readJsonMap(String key) async {
    final prefs = await _instance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> writeJsonMap(String key, Map<String, dynamic> value) async {
    final prefs = await _instance();
    await prefs.setString(key, jsonEncode(value));
  }

  Future<List<Map<String, dynamic>>> readJsonList(String key) async {
    final prefs = await _instance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map<Object?, Object?>>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } catch (_) {
      return const [];
    }
    return const [];
  }

  Future<void> writeJsonList(
    String key,
    List<Map<String, dynamic>> values,
  ) async {
    final prefs = await _instance();
    await prefs.setString(key, jsonEncode(values));
  }

  Future<List<String>?> readStringList(String key) async {
    final prefs = await _instance();
    return prefs.getStringList(key);
  }

  Future<void> writeStringList(String key, List<String> values) async {
    final prefs = await _instance();
    await prefs.setStringList(key, values);
  }
}
