class QrValidator {
  // Formato oficial: "VK-PROD-" seguido de letras, números o guiones
  static final RegExp _valkiricPattern = RegExp(r'^VK-PROD-[A-Z0-9_-]+$');

  /// Valida que el texto escaneado cumpla con el estándar de Valkiric
  static bool isValidProductQr(String? rawData) {
    if (rawData == null || rawData.trim().isEmpty) return false;
    return _valkiricPattern.hasMatch(rawData.trim());
  }

  /// Extrae únicamente el identificador del producto
  static String? extractProductId(String rawData) {
    if (!isValidProductQr(rawData)) return null;
    return rawData.trim().replaceFirst('VK-PROD-', '');
  }
}