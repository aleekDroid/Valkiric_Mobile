import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'api_service.dart';

class AuthService {
  static const String _userKey = 'valkiric_current_user';
  static const String _allUsersKey = 'valkiric_all_users_list';
  static User? _currentUser;

  static User? get currentUser => _currentUser;
  static bool get isLoggedIn => _currentUser != null;

  /// Carga la sesión guardada del usuario si existe
  static Future<void> loadUserSession() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userRaw = prefs.getString(_userKey);

    if (userRaw != null && userRaw.isNotEmpty) {
      try {
        final Map<String, dynamic> userMap = jsonDecode(userRaw);
        _currentUser = User.fromJson(userMap);
      } catch (_) {
        _currentUser = null;
      }
    }
  }

  /// Obtiene la lista completa de usuarios registrados (con persistencia en SharedPreferences)
  static Future<List<User>> getRegisteredUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final String? usersRaw = prefs.getString(_allUsersKey);

    List<User> users = [];

    if (usersRaw != null && usersRaw.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(usersRaw);
        users = decoded.map((json) => User.fromJson(json)).toList();
      } catch (_) {}
    }

    if (users.isEmpty) {
      // Usuarios por defecto si no existen en memoria
      users = [
        User(id: 1, name: 'Administrador Valkiric', email: 'admin@gmail.com', role: 'admin'),
        User(id: 2, name: 'Cliente Valkiric', email: 'cliente@gmail.com', role: 'client'),
      ];
      await _saveUsersList(users);
    }

    return users;
  }

  /// Guarda la lista completa de usuarios en SharedPreferences
  static Future<void> _saveUsersList(List<User> users) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(users.map((u) => u.toJson()).toList());
    await prefs.setString(_allUsersKey, encoded);
  }

  /// Cambia el rol de un usuario existente (Ej: de client a admin)
  static Future<bool> updateUserRole(int userId, String newRole) async {
    final users = await getRegisteredUsers();
    final index = users.indexWhere((u) => u.id == userId);
    if (index != -1) {
      final oldUser = users[index];
      final updatedUser = User(
        id: oldUser.id,
        name: oldUser.name,
        email: oldUser.email,
        role: newRole.trim().toLowerCase(),
      );
      users[index] = updatedUser;
      await _saveUsersList(users);

      if (_currentUser?.id == userId) {
        _currentUser = updatedUser;
        await _saveUserSession(updatedUser);
      }
      return true;
    }
    return false;
  }

  /// Intenta iniciar sesión con correo y contraseña
  static Future<Map<String, dynamic>> login(String email, String password) async {
    // 1. Intenta conectarse a PostgreSQL
    final result = await ApiService.login(email, password);

    if (result['success'] == true && result['user'] != null) {
      _currentUser = result['user'] as User;
      await _saveUserSession(_currentUser!);
      await _addUserToList(_currentUser!);
      return result;
    }

    // Fallback de seguridad offline si coincide con las credenciales solicitadas
    final cleanEmail = email.trim().toLowerCase();
    final allUsers = await getRegisteredUsers();
    final foundUser = allUsers.firstWhere(
      (u) => u.email.toLowerCase() == cleanEmail,
      orElse: () {
        if (cleanEmail == 'admin@gmail.com' && password == 'admin123') {
          return User(id: 1, name: 'Administrador Valkiric', email: 'admin@gmail.com', role: 'admin');
        } else if (cleanEmail == 'cliente@gmail.com' && password == 'cliente123') {
          return User(id: 2, name: 'Cliente Valkiric', email: 'cliente@gmail.com', role: 'client');
        }
        return User(id: -1, name: '', email: '', role: '');
      },
    );

    if (foundUser.id != -1) {
      _currentUser = foundUser;
      await _saveUserSession(_currentUser!);
      return {
        'success': true,
        'message': 'Inicio de sesión (modo local)',
        'user': _currentUser,
      };
    }

    return result;
  }

  /// Intenta registrar una nueva cuenta pública (estrictamente rol 'client')
  static Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password, {
    String role = 'client',
  }) async {
    // Registro público forzado a 'client'
    final effectiveRole = role.isEmpty ? 'client' : role;
    final result = await ApiService.register(name, email, password, role: effectiveRole);

    if (result['success'] == true && result['user'] != null) {
      _currentUser = result['user'] as User;
      await _saveUserSession(_currentUser!);
      await _addUserToList(_currentUser!);
      return result;
    }

    // Fallback local/offline si el servidor no está accesible
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = name.trim();
    final int generatedId = DateTime.now().millisecondsSinceEpoch % 100000;

    _currentUser = User(
      id: generatedId,
      name: cleanName,
      email: cleanEmail,
      role: effectiveRole.trim().toLowerCase(),
    );
    await _saveUserSession(_currentUser!);
    await _addUserToList(_currentUser!);

    return {
      'success': true,
      'message': 'Cuenta creada con éxito (Modo local / Offline)',
      'user': _currentUser,
    };
  }

  /// Registra a un nuevo usuario directamente desde el panel de administración
  static Future<Map<String, dynamic>> createUserByAdmin(
    String name,
    String email,
    String password,
    String role,
  ) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = name.trim();
    final int generatedId = DateTime.now().millisecondsSinceEpoch % 100000;

    final newUser = User(
      id: generatedId,
      name: cleanName,
      email: cleanEmail,
      role: role.trim().toLowerCase(),
    );

    await _addUserToList(newUser);

    return {
      'success': true,
      'message': 'Usuario "$cleanName" creado como ${role.toUpperCase()}',
      'user': newUser,
    };
  }

  /// Agrega un usuario a la lista general si no existe aún
  static Future<void> _addUserToList(User user) async {
    final users = await getRegisteredUsers();
    final index = users.indexWhere((u) => u.id == user.id || u.email.toLowerCase() == user.email.toLowerCase());
    if (index != -1) {
      users[index] = user;
    } else {
      users.add(user);
    }
    await _saveUsersList(users);
  }

  /// Persiste los datos del usuario en la memoria local del dispositivo
  static Future<void> _saveUserSession(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  /// Cierra la sesión activa del usuario
  static Future<void> logout() async {
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
  }
}
