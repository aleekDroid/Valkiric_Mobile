import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';

class ApiConfig {
  static String _customBaseUrl = '';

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

  /// Permite cambiar la URL base en tiempo de ejecución (ej: si usas un celular físico en Wi-Fi local)
  static void setCustomBaseUrl(String url) {
    _customBaseUrl = url;
  }
}
