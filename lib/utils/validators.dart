/// Utilidades de validación de formularios para Valkiric Mobile
class FormValidators {
  /// Valida que el nombre no esté vacío, tenga al menos 3 caracteres y contenga solo letras y espacios
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El nombre es obligatorio.';
    }
    final clean = value.trim();
    if (clean.length < 3) {
      return 'El nombre debe tener al menos 3 caracteres.';
    }
    final RegExp nameRegExp = RegExp(r"^[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$");
    if (!nameRegExp.hasMatch(clean)) {
      return 'El nombre solo puede contener letras y espacios.';
    }
    return null;
  }

  /// Valida que el correo electrónico cumpla con un formato válido estándar
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El correo electrónico es obligatorio.';
    }
    final clean = value.trim();
    final RegExp emailRegExp = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!emailRegExp.hasMatch(clean)) {
      return 'Ingresa un correo electrónico válido (ej. usuario@dominio.com).';
    }
    return null;
  }

  /// Valida que la contraseña cumpla los criterios mínimos de seguridad:
  /// - Mínimo 6 caracteres
  /// - Al menos una letra mayúscula
  /// - Al menos una letra minúscula
  /// - Al menos un número
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es obligatoria.';
    }
    if (value.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    if (!RegExp(r'[A-Z]').hasMatch(value)) {
      return 'Debe incluir al menos una letra mayúscula.';
    }
    if (!RegExp(r'[a-z]').hasMatch(value)) {
      return 'Debe incluir al menos una letra minúscula.';
    }
    if (!RegExp(r'[0-9]').hasMatch(value)) {
      return 'Debe incluir al menos un número.';
    }
    return null;
  }

  /// Valida la confirmación de la contraseña
  static String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Por favor confirma tu contraseña.';
    }
    if (value != password) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  // Métodos auxiliares para retroalimentación visual en tiempo real
  static bool hasMinLength(String pwd) => pwd.length >= 6;
  static bool hasUppercase(String pwd) => RegExp(r'[A-Z]').hasMatch(pwd);
  static bool hasLowercase(String pwd) => RegExp(r'[a-z]').hasMatch(pwd);
  static bool hasNumber(String pwd) => RegExp(r'[0-9]').hasMatch(pwd);

  static bool isPasswordStrong(String pwd) {
    return hasMinLength(pwd) && hasUppercase(pwd) && hasLowercase(pwd) && hasNumber(pwd);
  }
}
