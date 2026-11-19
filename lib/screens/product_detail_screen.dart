import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';

class ProductDetailScreen extends StatelessWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context) {
    // 1. Buscamos el producto en el catálogo
    final Product? product = ProductService.findProductById(productId);

    return Scaffold(
      backgroundColor: const Color(0xFF121214),
      appBar: AppBar(
        title: const Text('DETALLES VALKIRIC'),
        backgroundColor: const Color(0xFF1E1E24),
      ),
      body: product == null
          ? _buildNotFoundView(context)
          : _buildProductView(context, product),
    );
  }

  // Vista en caso de que el código no exista en el inventario
  Widget _buildNotFoundView(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 80, color: Colors.redAccent),
            const SizedBox(height: 16),
            const Text(
              'Producto no encontrado',
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'El código "VK-PROD-$productId" tiene un formato válido pero no está registrado en el inventario actual.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC5A059),
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('VOLVER A ESCANEAR'),
            ),
          ],
        ),
      ),
    );
  }

  // Vista cuando el producto sí existe
  Widget _buildProductView(BuildContext context, Product prod) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: const Color(0xFF26262E),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFC5A059), width: 2),
              ),
              child: const Icon(Icons.fitness_center, size: 70, color: Color(0xFFC5A059)),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                prod.category.toUpperCase(),
                style: const TextStyle(color: Color(0xFFC5A059), fontSize: 12, fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: prod.inStock ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: prod.inStock ? Colors.green : Colors.redAccent),
                ),
                child: Text(
                  prod.inStock ? 'EN STOCK' : 'AGOTADO',
                  style: TextStyle(
                    color: prod.inStock ? Colors.greenAccent : Colors.redAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            prod.name,
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          // Precios y descuentos
          Row(
            children: [
              Text(
                '\$${prod.finalPrice.toStringAsFixed(2)} MXN',
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
              ),
              if (prod.discount > 0) ...[
                const SizedBox(width: 12),
                Text(
                  '\$${prod.price.toStringAsFixed(2)}',
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 16,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '-${prod.discount}%',
                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Text(
            prod.description,
            style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: prod.inStock ? const Color(0xFFC5A059) : Colors.grey.shade800,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: prod.inStock
                  ? () async {
                      await CartService.addProduct(prod);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Producto agregado a tu orden Valkiric.'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  : null,
              child: Text(
                prod.inStock ? 'AGREGAR AL PEDIDO' : 'ARTÍCULO NO DISPONIBLE',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}