import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String _prefKey = 'valkiric_custom_api_url';
  static const String _productionUrl = 'https://valkiric-mobile.vercel.app/api';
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

  /// Retorna la URL base activa para conectar con la API en Vercel & Supabase
  static String get baseUrl {
    if (_customBaseUrl.isNotEmpty) {
      return _customBaseUrl;
    }
    return _productionUrl;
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
