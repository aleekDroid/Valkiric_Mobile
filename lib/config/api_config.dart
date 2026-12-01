import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String _prefKey = 'valkiric_custom_api_url';
  static String _customBaseUrl = '';

  /// Carga la URL personalizada previa almacenada en SharedPreferences al arrancar
  static Future<void> loadSavedBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedUrl = prefs.getString(_prefKey);
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        _customBaseUrl = savedUrl.trim();
      }
    } catch (_) {}
  }

  /// Retorna la URL base activa para conectar con el backend de PostgreSQL
  static String get baseUrl {
    if (_customBaseUrl.isNotEmpty) {
      return _customBaseUrl;
    }

    if (kIsWeb) {
      return 'http://localhost:3000/api';
    }

    try {
      if (Platform.isAndroid) {
        // IP por defecto para conectarse desde el emulador Android a localhost del host
        return 'http://10.0.2.2:3000/api';
      }
    } catch (_) {}

    return 'http://localhost:3000/api';
  }

  /// Permite cambiar la URL base en tiempo de ejecución y la persiste localmente
  static Future<void> setCustomBaseUrl(String url) async {
    final cleanUrl = url.trim();
    _customBaseUrl = cleanUrl;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (cleanUrl.isEmpty) {
        await prefs.remove(_prefKey);
      } else {
        await prefs.setString(_prefKey, cleanUrl);
      }
    } catch (_) {}
  }
}
