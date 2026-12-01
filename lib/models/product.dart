class Product {
  final String id;
  final String name;
  final String category;
  final double price;
  final String description;
  int stockQuantity;
  final int discount; 

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.description,
    this.stockQuantity = 15,
    bool? inStock,
    this.discount = 0,
  }) {
    if (inStock == false) {
      stockQuantity = 0;
    }
  }

  /// Determina si hay inventario disponible
  bool get inStock => stockQuantity > 0;

  set inStock(bool value) {
    if (!value) {
      stockQuantity = 0;
    } else if (stockQuantity == 0) {
      stockQuantity = 15;
    }
  }

  // Calcula el precio final si tiene oferta activa
  double get finalPrice {
    if (discount <= 0) return price;
    return price * (1 - (discount / 100));
  }
}
