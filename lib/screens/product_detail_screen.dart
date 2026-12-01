import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/product.dart';
import '../services/cart_service.dart';
import '../services/product_service.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;

  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _selectedQuantity = 1;

  void _showProductQrDialog(BuildContext context, Product prod) {
    final qrData = 'VK-PROD-${prod.id}';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFC5A059), width: 1.5),
        ),
        title: Column(
          children: [
            const Icon(Icons.qr_code_2, color: Color(0xFFC5A059), size: 36),
            const SizedBox(height: 6),
            const Text(
              'ETIQUETA OFICIAL VALKIRIC',
              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              prod.name,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 220,
              height: 220,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 200.0,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF121214),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFC5A059)),
              ),
              child: Text(
                qrData,
                style: const TextStyle(color: Color(0xFFC5A059), fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Apunta la cámara de la app hacia este código QR para escanearlo.',
              style: TextStyle(color: Colors.white54, fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC5A059),
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(context),
              child: const Text('CERRAR', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Buscamos el producto en el catálogo
    final Product? product = ProductService.findProductById(widget.productId);

    return Scaffold(
      backgroundColor: const Color(0xFF121214),
      appBar: AppBar(
        title: const Text('DETALLES VALKIRIC'),
        backgroundColor: const Color(0xFF1E1E24),
        actions: [
          if (product != null)
            IconButton(
              icon: const Icon(Icons.qr_code_2, color: Color(0xFFC5A059)),
              tooltip: 'Ver Código QR Escaneable',
              onPressed: () => _showProductQrDialog(context, product),
            ),
        ],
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
              'El código "VK-PROD-${widget.productId}" tiene un formato válido pero no está registrado en el inventario actual.',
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
    final inCart = CartService.getQuantityInCart(prod.id);

    return SingleChildScrollView(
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
                child: Row(
                  children: [
                    Icon(
                      prod.inStock ? Icons.inventory_2_outlined : Icons.cancel_outlined,
                      size: 14,
                      color: prod.inStock ? Colors.greenAccent : Colors.redAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      prod.inStock ? 'STOCK: ${prod.stockQuantity} UNIDADES' : 'AGOTADO',
                      style: TextStyle(
                        color: prod.inStock ? Colors.greenAccent : Colors.redAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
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
          if (inCart > 0) ...[
            const SizedBox(height: 12),
            Text(
              'Actualmente tienes $inCart unidad(es) en tu carrito.',
              style: const TextStyle(color: Color(0xFFC5A059), fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 16),

          // Botón Ver Código QR Escaneable
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFC5A059),
              side: const BorderSide(color: Color(0xFFC5A059)),
              minimumSize: const Size(double.infinity, 44),
            ),
            onPressed: () => _showProductQrDialog(context, prod),
            icon: const Icon(Icons.qr_code_2, size: 20),
            label: const Text('VER CÓDIGO QR ESCANEABLE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
          const SizedBox(height: 16),

          // Selector de Cantidades (Si hay stock)
          if (prod.inStock) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E1E24),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'CANTIDAD:',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Row(
                    children: [
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF26262E),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.remove, color: Colors.white),
                        onPressed: _selectedQuantity > 1
                            ? () => setState(() => _selectedQuantity--)
                            : null,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text(
                          '$_selectedQuantity',
                          style: const TextStyle(
                            color: Color(0xFFC5A059),
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF26262E),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.add, color: Colors.white),
                        onPressed: _selectedQuantity < prod.stockQuantity
                            ? () => setState(() => _selectedQuantity++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('SUBTOTAL ESTIMADO:', style: TextStyle(color: Colors.white60, fontSize: 12)),
                Text(
                  '\$${(prod.finalPrice * _selectedQuantity).toStringAsFixed(2)} MXN',
                  style: const TextStyle(color: Color(0xFFC5A059), fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
          ],

          const SizedBox(height: 28),

          // Botón Agregar al Pedido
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
                      final messenger = ScaffoldMessenger.of(context);
                      final res = await CartService.addProduct(prod, quantity: _selectedQuantity);

                      if (res['success'] == true) {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(res['message'] ?? 'Producto agregado a tu orden Valkiric.'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        setState(() {});
                      } else {
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(res['message'] ?? 'No hay suficiente stock.'),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    }
                  : null,
              child: Text(
                prod.inStock
                    ? 'AGREGAR ($_selectedQuantity) AL PEDIDO'
                    : 'ARTÍCULO NO DISPONIBLE',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
