class Product {
  final String id;
  final String name;
  final String category;
  final double price;
  final String description;
  bool inStock;
  final int discount; 

  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.description,
    required this.inStock,
    this.discount = 0,
  });

  // Calcula el precio final si tiene oferta activa
  double get finalPrice {
    if (discount <= 0) return price;
    return price * (1 - (discount / 100));
  }
}
