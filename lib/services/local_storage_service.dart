import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static const _kSignupKey = 'signup_records';
  static const _kLoginKey = 'login_records';
  static const _kEmotionHistoryKey = 'emotion_history_records';

  // Record a signup event; do NOT store plain password for privacy.
  static Future<void> addSignupRecord({
    required String name,
    required String username,
    required String email,
    required String role,
    required DateTime dob,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kSignupKey) ?? <String>[];
    final data = {
      'name': name,
      'username': username,
      'email': email,
      'role': role,
      'dob': dob.toIso8601String(),
      'ts': DateTime.now().toIso8601String(),
    };
    list.add(jsonEncode(data));
    await prefs.setStringList(_kSignupKey, list);
  }

  static Future<void> addLoginRecord({
    required String username,
    required bool success,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kLoginKey) ?? <String>[];
    final data = {
      'username': username,
      'success': success,
      'ts': DateTime.now().toIso8601String(),
    };
    list.add(jsonEncode(data));
    await prefs.setStringList(_kLoginKey, list);
  }

  static Future<void> addEmotionHistoryRecord({
    required String username,
    required String emotion,
    required DateTime timestamp,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kEmotionHistoryKey) ?? <String>[];
    final data = {
      'username': username,
      'emotion': emotion,
      'timestamp': timestamp.toIso8601String(),
    };
    list.add(jsonEncode(data));
    await prefs.setStringList(_kEmotionHistoryKey, list);
  }

  static Future<List<Map<String, dynamic>>> getSignupRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kSignupKey) ?? <String>[];
    return list.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  static Future<List<Map<String, dynamic>>> getLoginRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kLoginKey) ?? <String>[];
    return list.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  static Future<List<Map<String, dynamic>>> getEmotionHistoryRecords() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kEmotionHistoryKey) ?? <String>[];
    return list.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
  }

  static Future<Map<String, dynamic>?> findSignupByUsername(String username) async {
    final all = await getSignupRecords();
    try {
      return all.firstWhere(
        (r) => (r['username'] as String).toLowerCase() == username.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Returns the username of the last successful login, if any.
  static Future<String?> getLastSuccessfulLoginUsername() async {
    final logs = await getLoginRecords();
    for (int i = logs.length - 1; i >= 0; i--) {
      final r = logs[i];
      if (r['success'] == true) return r['username'] as String?;
    }
    return null;
  }

  /// Update stored signup fields for a given username.
  /// Returns true if an update occurred, false if user not found.
  static Future<bool> updateSignupRecord(
    String username, {
    String? name,
    String? email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kSignupKey) ?? <String>[];
    bool updated = false;
    for (int i = 0; i < list.length; i++) {
      final map = jsonDecode(list[i]) as Map<String, dynamic>;
      if ((map['username'] as String).toLowerCase() == username.toLowerCase()) {
        if (name != null) map['name'] = name;
        if (email != null) map['email'] = email;
        list[i] = jsonEncode(map);
        updated = true;
        break;
      }
    }
    if (updated) {
      await prefs.setStringList(_kSignupKey, list);
    }
    return updated;
  }
}
