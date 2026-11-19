import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/auth_service.dart';
import '../services/product_service.dart';
import 'cart_screen.dart';
import 'login_screen.dart';
import 'scanner_screen.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Product> _filteredResults = [];
  bool _isSearching = false;
  bool _isLoadingDb = false;

  @override
  void initState() {
    super.initState();
    _refreshProductsFromDb();
  }

  Future<void> _refreshProductsFromDb() async {
    setState(() => _isLoadingDb = true);
    await ProductService.loadProductsFromDb();
    if (mounted) {
      setState(() => _isLoadingDb = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      if (query.trim().isEmpty) {
        _isSearching = false;
        _filteredResults = [];
      } else {
        _isSearching = true;
        _filteredResults = ProductService.searchProducts(query);
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _isSearching = false;
      _filteredResults = [];
    });
  }

  void _handleLogout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final offers = ProductService.getFeaturedOffers();
    final allProducts = ProductService.getAllProducts();

    return Scaffold(
      backgroundColor: const Color(0xFF121214),
      appBar: AppBar(
        title: const Text('VALKIRIC'),
        backgroundColor: const Color(0xFF1E1E24),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_bag_outlined, color: Color(0xFFC5A059)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const CartScreen()),
              );
            },
            tooltip: 'Ver pedido',
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white54),
            onPressed: _handleLogout,
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFFC5A059),
        backgroundColor: const Color(0xFF1E1E24),
        onRefresh: _refreshProductsFromDb,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          children: [
            // User Header Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E24),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFFC5A059).withValues(alpha: 0.2),
                    child: const Icon(Icons.person, color: Color(0xFFC5A059), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'Usuario Valkiric',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          user?.email ?? 'admin@gmail.com',
                          style: const TextStyle(color: Color(0xFFC5A059), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.green, width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.cloud_done, size: 12, color: Colors.greenAccent),
                        SizedBox(width: 4),
                        Text(
                          'EN LÍNEA',
                          style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_isLoadingDb) const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(color: Color(0xFFC5A059), backgroundColor: Colors.transparent),
            ),
            const SizedBox(height: 16),

            // 1. Barra de búsqueda interactiva
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E24),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isSearching ? const Color(0xFFC5A059) : Colors.white12,
                ),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Buscar por nombre de producto',
                  hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFFC5A059)),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, color: Colors.white54, size: 20),
                          onPressed: _clearSearch,
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // 2. Contenido dinámico (Resultados de búsqueda o Catálogo Completo)
            if (_isSearching) ...[
              _buildSearchResultsSection(),
            ] else ...[
              _buildDefaultCatalogContent(offers, allProducts),
            ],

            const SizedBox(height: 90),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFC5A059),
        foregroundColor: Colors.black,
        icon: const Icon(Icons.qr_code_scanner),
        label: const Text('ESCANEAR ETIQUETA', style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ScannerScreen()),
          );
        },
      ),
    );
  }

  // Sección cuando el usuario busca un término
  Widget _buildSearchResultsSection() {
    if (_filteredResults.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40.0),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.search_off, size: 54, color: Colors.white38),
              const SizedBox(height: 12),
              Text(
                'Sin coincidencias para "${_searchController.text}"',
                style: const TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 6),
              const Text(
                'Prueba con Creatina, Cinturón, Proteína o Straps',
                style: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RESULTADOS ENCONTRADOS (${_filteredResults.length})',
          style: const TextStyle(color: Color(0xFFC5A059), fontSize: 12, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ..._filteredResults.map((item) => _buildProductCard(item)),
      ],
    );
  }

  // Contenido habitual: Banner de hardware, Ofertas y Todo el catálogo
  Widget _buildDefaultCatalogContent(List<Product> offers, List<Product> allProducts) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Banner informativo de la tienda
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2B261D), Color(0xFF1E1E24)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFC5A059), width: 1.5),
          ),
          child: Row(
            children: [
              const Icon(Icons.sensors, size: 42, color: Color(0xFFC5A059)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text(
                      'Busca y encuentra tus productos favoritos',
                      style: TextStyle(color: Color(0xFFC5A059), fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Usa la cámara de tu dispositivo para leer etiquetas físicas y obtener resultados en vivo.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Sección de Ofertas Flash
        const Text(
          'OFERTAS FLASH',
          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...offers.map((item) => _buildProductCard(item)),

        const SizedBox(height: 20),

        // Catálogo General completo
        const Text(
          'TODOS LOS PRODUCTOS',
          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...allProducts.map((item) => _buildProductCard(item)),
      ],
    );
  }

  // Tarjeta individual de producto
  Widget _buildProductCard(Product item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24),
        borderRadius: BorderRadius.circular(10),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF26262E),
          child: Icon(
            item.inStock ? Icons.fitness_center : Icons.block,
            color: item.inStock ? const Color(0xFFC5A059) : Colors.redAccent,
            size: 20,
          ),
        ),
        title: Text(
          item.name,
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.category, style: const TextStyle(color: Colors.white38, fontSize: 11)),
            const SizedBox(height: 2),
            Text(
              '\$${item.finalPrice.toStringAsFixed(2)} MXN${item.discount > 0 ? ' (-${item.discount}%)' : ''}',
              style: TextStyle(
                color: item.discount > 0 ? const Color(0xFFC5A059) : Colors.white70,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 13, color: Colors.white38),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProductDetailScreen(productId: item.id),
            ),
          );
        },
      ),
    );
  }
}
