import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product.dart';
import '../models/user.dart';
import 'api_service.dart';
import 'product_service.dart';

class CartItem {
  final Product product;
  int quantity;

  CartItem({required this.product, this.quantity = 1});
}

class CartService {
  static const String _cacheKey = 'valkiric_order_cache';
  static final List<CartItem> _items = [];

  /// Retorna los elementos actuales en el pedido
  static List<CartItem> get items => _items;

  /// Carga los datos guardados en caché local al iniciar
  static Future<void> loadCartFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final String? cachedData = prefs.getString(_cacheKey);

    if (cachedData != null && cachedData.isNotEmpty) {
      _items.clear();
      final List<dynamic> decodedList = jsonDecode(cachedData);

      for (var entry in decodedList) {
        final String prodId = entry['id'];
        final int qty = entry['quantity'] ?? 1;

        final prod = ProductService.findProductById(prodId);
        if (prod != null) {
          _items.add(CartItem(product: prod, quantity: qty));
        }
      }
    }
  }

  /// Guarda el estado actual en la memoria del dispositivo
  static Future<void> _saveToCache() async {
    final prefs = await SharedPreferences.getInstance();
    final List<Map<String, dynamic>> rawList = _items.map((item) {
      return {
        'id': item.product.id,
        'quantity': item.quantity,
      };
    }).toList();

    await prefs.setString(_cacheKey, jsonEncode(rawList));
  }

  /// Agrega un producto al pedido y persiste en almacenamiento
  static Future<void> addProduct(Product product) async {
    final existingIndex = _items.indexWhere((item) => item.product.id == product.id);

    if (existingIndex >= 0) {
      _items[existingIndex].quantity++;
    } else {
      _items.add(CartItem(product: product, quantity: 1));
    }

    await _saveToCache();
  }

  /// Elimina un producto del pedido
  static Future<void> removeProduct(String productId) async {
    _items.removeWhere((item) => item.product.id == productId);
    await _saveToCache();
  }

  /// Vacía todo el pedido y limpia la caché
  static Future<void> clearCart() async {
    _items.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
  }

  /// Calcula el costo total del pedido
  static double getTotalPrice() {
    return _items.fold(0.0, (sum, item) => sum + (item.product.finalPrice * item.quantity));
  }

  /// Finaliza el pedido enviando la información a PostgreSQL
  static Future<bool> checkout(User? user) async {
    if (_items.isEmpty) return false;

    final itemsPayload = _items.map((item) => {
      'productId': item.product.id,
      'productName': item.product.name,
      'unitPrice': item.product.finalPrice,
      'quantity': item.quantity,
    }).toList();

    final double total = getTotalPrice();

    final bool success = await ApiService.sendOrderToDb(
      userId: user?.id,
      userEmail: user?.email ?? 'invitado@valkiric.com',
      items: itemsPayload,
      totalAmount: total,
    );

    // Vaciamos el carrito tras procesar
    await clearCart();
    return success;
  }
}
