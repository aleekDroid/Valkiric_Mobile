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

  /// Agrega un producto al pedido con validación de stock
  static Future<Map<String, dynamic>> addProduct(Product product, {int quantity = 1}) async {
    final existingIndex = _items.indexWhere((item) => item.product.id == product.id);
    final currentInCart = existingIndex >= 0 ? _items[existingIndex].quantity : 0;
    final targetQuantity = currentInCart + quantity;

    if (targetQuantity > product.stockQuantity) {
      final availableToAdd = product.stockQuantity - currentInCart;
      return {
        'success': false,
        'message': availableToAdd > 0
            ? 'Solo puedes agregar $availableToAdd unidades más (Stock: ${product.stockQuantity})'
            : 'Ya tienes el límite en el carrito (Stock: ${product.stockQuantity})',
      };
    }

    if (existingIndex >= 0) {
      _items[existingIndex].quantity = targetQuantity;
    } else {
      _items.add(CartItem(product: product, quantity: quantity));
    }

    await _saveToCache();
    return {
      'success': true,
      'message': '${quantity}x ${product.name} agregado al pedido',
    };
  }

  /// Modifica la cantidad de un ítem existente en el carrito
  static Future<Map<String, dynamic>> updateQuantity(String productId, int newQuantity) async {
    final index = _items.indexWhere((item) => item.product.id == productId);
    if (index < 0) return {'success': false, 'message': 'Ítem no encontrado'};

    final item = _items[index];

    if (newQuantity <= 0) {
      await removeProduct(productId);
      return {'success': true, 'message': 'Eliminado del pedido'};
    }

    if (newQuantity > item.product.stockQuantity) {
      return {
        'success': false,
        'message': 'Límite de stock alcanzado (${item.product.stockQuantity} unidades)',
      };
    }

    item.quantity = newQuantity;
    await _saveToCache();
    return {'success': true, 'message': 'Cantidad actualizada'};
  }

  /// Retorna la cantidad que el usuario ya tiene en su carrito para un producto
  static int getQuantityInCart(String productId) {
    final index = _items.indexWhere((item) => item.product.id == productId);
    return index >= 0 ? _items[index].quantity : 0;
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

  /// Finaliza el pedido retornando el resultado detallado (orderId, total, lista de ítems)
  static Future<Map<String, dynamic>> checkoutWithDetails(User? user) async {
    if (_items.isEmpty) {
      return {'success': false, 'message': 'El carrito está vacío'};
    }

    final List<CartItem> currentSnapshot = List.from(_items);
    final double total = getTotalPrice();

    final itemsPayload = _items.map((item) => {
      'productId': item.product.id,
      'productName': item.product.name,
      'unitPrice': item.product.finalPrice,
      'quantity': item.quantity,
    }).toList();

    final result = await ApiService.sendOrderToDbDetailed(
      userId: user?.id,
      userEmail: user?.email ?? 'invitado@valkiric.com',
      items: itemsPayload,
      totalAmount: total,
    );

    await clearCart();

    return {
      'success': result['success'] == true,
      'orderId': result['orderId'] ?? 'TEMP_${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
      'items': currentSnapshot,
      'total': total,
      'isOffline': result['success'] != true,
    };
  }

  /// Finaliza el pedido enviando la información a PostgreSQL
  static Future<bool> checkout(User? user) async {
    final res = await checkoutWithDetails(user);
    return res['success'] == true;
  }
}
