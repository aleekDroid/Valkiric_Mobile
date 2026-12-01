import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/product.dart';
import '../models/user.dart';

class ApiService {
  /// Intenta iniciar sesión contra la base de datos PostgreSQL
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/login');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim(),
          'password': password.trim(),
        }),
      ).timeout(const Duration(seconds: 5));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final user = User.fromJson(data['user']);
        return {
          'success': true,
          'message': data['message'] ?? 'Bienvenido',
          'user': user,
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Credenciales inválidas',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'No se pudo conectar con el servidor. ($e)',
      };
    }
  }

  /// Intenta registrar un nuevo usuario en la base de datos PostgreSQL
  static Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password, {
    String role = 'client',
  }) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/auth/register');
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name.trim(),
          'email': email.trim(),
          'password': password.trim(),
          'role': role.trim(),
        }),
      ).timeout(const Duration(seconds: 5));

      final data = jsonDecode(response.body);

      if ((response.statusCode == 200 || response.statusCode == 201) && data['success'] == true) {
        final user = User.fromJson(data['user']);
        return {
          'success': true,
          'message': data['message'] ?? 'Registro exitoso',
          'user': user,
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Error al registrar el usuario',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'No se pudo conectar con el servidor. ($e)',
      };
    }
  }

  /// Obtiene la lista completa de productos desde la base de datos PostgreSQL
  static Future<List<Product>?> fetchProductsFromDb() async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/products');
      final response = await http.get(url).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.map((json) {
          return Product(
            id: json['id'],
            name: json['name'],
            category: json['category'],
            price: (json['price'] as num).toDouble(),
            discount: json['discount'] ?? 0,
            description: json['description'] ?? '',
            stockQuantity: json['stockQuantity'] ?? (json['inStock'] == false ? 0 : 15),
            inStock: json['inStock'] ?? true,
          );
        }).toList();
      }
    } catch (e) {
      // Ignorar error si el backend está inaccesible y usar fallback local
    }
    return null;
  }

  /// Actualiza la información y el stock de un producto en la base de datos PostgreSQL
  static Future<bool> updateProductInDb(Product product) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/products/${product.id}');
      final response = await http.put(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': product.name,
          'price': product.price,
          'discount': product.discount,
          'description': product.description,
          'stockQuantity': product.stockQuantity,
          'inStock': product.inStock,
        }),
      ).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['success'] == true;
      }
    } catch (_) {}
    return false;
  }

  /// Guarda la orden realizada en PostgreSQL retornando detalles del pedido (Order ID, estado, etc.)
  static Future<Map<String, dynamic>> sendOrderToDbDetailed({
    required int? userId,
    required String userEmail,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    String? idempotencyKey,
  }) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/orders');
      final key = idempotencyKey ?? 'idemp_${DateTime.now().millisecondsSinceEpoch}_${userId ?? 0}';

      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'X-Idempotency-Key': key,
        },
        body: jsonEncode({
          'userId': userId,
          'userEmail': userEmail,
          'items': items,
          'totalAmount': totalAmount,
          'idempotencyKey': key,
        }),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return {
          'success': data['success'] == true,
          'orderId': data['orderId'],
          'message': data['message'] ?? 'Pedido registrado',
        };
      }
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
    return {'success': false, 'message': 'Respuesta inválida'};
  }

  /// Guarda la orden realizada en PostgreSQL con soporte para HTTP 201 e Idempotencia (DEF-03 & DEF-05)
  static Future<bool> sendOrderToDb({
    required int? userId,
    required String userEmail,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    String? idempotencyKey,
  }) async {
    final result = await sendOrderToDbDetailed(
      userId: userId,
      userEmail: userEmail,
      items: items,
      totalAmount: totalAmount,
      idempotencyKey: idempotencyKey,
    );
    return result['success'] == true;
  }

  /// Obtiene el historial completo de pedidos para el panel de administración
  static Future<List<Map<String, dynamic>>?> fetchAllOrdersFromDb() async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/orders');
      final response = await http.get(url).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final List<dynamic> list = jsonDecode(response.body);
        return list.cast<Map<String, dynamic>>();
      }
    } catch (_) {}
    return null;
  }
}
