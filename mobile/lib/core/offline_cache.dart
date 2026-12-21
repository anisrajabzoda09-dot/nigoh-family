// Файл: кэши офлайн — охирин маълумоти сервер (оила, фарзанд, чат) дар телефон нигоҳ дошта мешавад,
// то барнома бе интернет ҳам кушода шавад ва холӣ набошад.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';

class OfflineCache {
  OfflineCache._();

  static const _prefix = 'nigoh.offline.';

  /// Агар хотираи телефон ҷавоб надиҳад, барнома интизор намемонад.
  static Future<SharedPreferences> _prefs() => SharedPreferences.getInstance()
      .timeout(const Duration(milliseconds: 400));

  /// Оё охирин дархост ба сервер нарасид (барои лентаи «Офлайн»).
  static final offline = ValueNotifier<bool>(false);

  /// Хатои шабака (сервер ҷавоб надод), на хатои сервер (4xx/5xx).
  static bool isNetworkError(Object error) =>
      error is ApiException && error.statusCode == null;

  static Future<void> save(String key, Object? json) async {
    try {
      final prefs = await _prefs();
      await prefs.setString(
        '$_prefix$key',
        jsonEncode({'at': DateTime.now().toIso8601String(), 'data': json}),
      );
    } catch (_) {}
  }

  static Future<({Object? data, DateTime? at})?> load(String key) async {
    try {
      final raw = (await _prefs()).getString('$_prefix$key');
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return (
        data: decoded['data'],
        at: DateTime.tryParse(decoded['at']?.toString() ?? ''),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> remove(String key) async {
    try {
      await (await _prefs()).remove('$_prefix$key');
    } catch (_) {}
  }

  /// Ҳангоми баромадан аз ҳисоб ҳамаи кэш пок мешавад.
  static Future<void> clearAll() async {
    try {
      final prefs = await _prefs();
      for (final k
          in prefs.getKeys().where((k) => k.startsWith(_prefix)).toList()) {
        await prefs.remove(k);
      }
    } catch (_) {}
  }
}
