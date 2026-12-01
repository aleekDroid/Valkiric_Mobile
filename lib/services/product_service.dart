import '../models/product.dart';
import 'api_service.dart';

class ProductService {
  // Catálogo en memoria (inicia con respaldo local)
  static final List<Product> _catalog = [
    Product(
      id: 'CREATINA',
      name: 'Creatina Monohidratada Valhalla 500g',
      category: 'Fuerza & Rendimiento',
      price: 650.00,
      discount: 10,
      description: '100% pura y micronizada para máxima absorción. Sin saborizantes ni aditivos.',
      stockQuantity: 15,
      inStock: true,
    ),
    Product(
      id: 'PROTEINA',
      name: 'Proteína Hidrolizada Berserker 2kg',
      category: 'Proteínas & Masa',
      price: 1350.00,
      discount: 0,
      description: 'Aislado de suero de leche de ultra rápida asimilación. 28g de proteína por porción.',
      stockQuantity: 8,
      inStock: true,
    ),
    Product(
      id: 'PREWORKOUT',
      name: 'Pre-Workout RAGNAROK 300g',
      category: 'Energía Extrema',
      price: 580.00,
      discount: 15,
      description: 'Fórmula cargada con beta-alanina, cafeína anhidra y citrulina para bombeos brutales.',
      stockQuantity: 0,
      inStock: false,
    ),
    Product(
      id: 'SHAKER',
      name: 'Shaker Metálico Odín 750ml',
      category: 'Accesorios',
      price: 290.00,
      discount: 0,
      description: 'Acero inoxidable térmico, antiderrame y libre de BPA.',
      stockQuantity: 25,
      inStock: true,
    ),
    Product(
      id: 'CINTURON',
      name: 'Cinturón de Levantamiento Mjolnir 10mm',
      category: 'Accesorios & Powerlifting',
      price: 1100.00,
      discount: 20,
      description: 'Cuero genuino de alta densidad con palanca de acero templado para máxima presión intraabdominal.',
      stockQuantity: 5,
      inStock: true,
    ),
    Product(
      id: 'STRAPS',
      name: 'Straps de Agarre Sigurd (Par)',
      category: 'Accesorios & Powerlifting',
      price: 220.00,
      discount: 0,
      description: 'Algodón reforzado con soporte de neopreno en muñeca para peso muerto pesado.',
      stockQuantity: 12,
      inStock: true,
    ),
    Product(
      id: 'EAA',
      name: 'Aminoácidos Esenciales EAA Valkiria 400g',
      category: 'Recuperación & Intra-Entreno',
      price: 520.00,
      discount: 5,
      description: 'Matriz completa de 9 aminoácidos esenciales con electrolitos para hidratación muscular.',
      stockQuantity: 10,
      inStock: true,
    ),
    Product(
      id: 'MULTIVIT',
      name: 'Complejo Multivitamínico Asgard 90 Caps',
      category: 'Salud & Bienestar',
      price: 340.00,
      discount: 0,
      description: 'Vitaminas, minerales de alta biodisponibilidad y antioxidantes para atletas de alto rendimiento.',
      stockQuantity: 20,
      inStock: true,
    ),
  ];

  /// Carga la lista dinámica de productos desde PostgreSQL
  static Future<void> loadProductsFromDb() async {
    final dbProducts = await ApiService.fetchProductsFromDb();
    if (dbProducts != null && dbProducts.isNotEmpty) {
      _catalog.clear();
      _catalog.addAll(dbProducts);
    }
  }

  /// Actualiza las propiedades de un producto y sincroniza con PostgreSQL
  static Future<bool> updateProduct(Product updatedProduct) async {
    final index = _catalog.indexWhere((p) => p.id.toUpperCase() == updatedProduct.id.toUpperCase());
    if (index >= 0) {
      _catalog[index] = updatedProduct;
    } else {
      _catalog.add(updatedProduct);
    }
    return await ApiService.updateProductInDb(updatedProduct);
  }

  /// Retorna todo el inventario
  static List<Product> getAllProducts() => _catalog;

  /// Retorna únicamente los productos con descuento activo
  static List<Product> getFeaturedOffers() {
    return _catalog.where((p) => p.discount > 0).toList();
  }

  /// Busca un producto exacto por su ID de etiqueta (ej: 'CREATINA')
  static Product? findProductById(String id) {
    try {
      return _catalog.firstWhere(
        (prod) => prod.id.toUpperCase() == id.toUpperCase(),
      );
    } catch (_) {
      return null;
    }
  }

  /// Filtra productos en tiempo real por coincidencia en nombre, categoría o ID
  static List<Product> searchProducts(String query) {
    final cleanQuery = query.toLowerCase().trim();
    if (cleanQuery.isEmpty) return [];

    return _catalog.where((prod) {
      final nameMatches = prod.name.toLowerCase().contains(cleanQuery);
      final categoryMatches = prod.category.toLowerCase().contains(cleanQuery);
      final idMatches = prod.id.toLowerCase().contains(cleanQuery);
      return nameMatches || categoryMatches || idMatches;
    }).toList();
  }
}
