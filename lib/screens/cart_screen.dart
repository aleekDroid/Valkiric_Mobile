import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/cart_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isProcessing = false;

  void _clearOrder() async {
    await CartService.clearCart();
    setState(() {});
  }

  void _handleCheckout() async {
    if (CartService.items.isEmpty || _isProcessing) return;

    setState(() => _isProcessing = true);

    final user = AuthService.currentUser;
    final result = await CartService.checkoutWithDetails(user);

    if (!mounted) return;
    setState(() => _isProcessing = false);

    _showOrderTicketDialog(result);
  }

  void _showOrderTicketDialog(Map<String, dynamic> result) {
    final orderId = result['orderId'];
    final items = (result['items'] as List<CartItem>?) ?? [];
    final double total = result['total'] ?? 0.0;
    final bool isOffline = result['isOffline'] == true;
    final String qrCodeText = 'VK-ORDER-$orderId';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFC5A059), width: 1.5),
        ),
        title: Column(
          children: [
            const Icon(Icons.receipt_long, color: Color(0xFFC5A059), size: 40),
            const SizedBox(height: 8),
            const Text(
              'TICKET DE COMPRA EN SUCURSAL',
              style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'FOLIO: #$orderId',
              style: const TextStyle(color: Color(0xFFC5A059), fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF121214),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    ...items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${item.quantity}x ${item.product.name}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '\$${(item.product.finalPrice * item.quantity).toStringAsFixed(2)}',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    )),
                    const Divider(color: Colors.white24, height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL PAGADO', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                        Text(
                          '\$${total.toStringAsFixed(2)} MXN',
                          style: const TextStyle(color: Color(0xFFC5A059), fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // QR Code Visual Box
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.qr_code_2, size: 120, color: Colors.black),
                    const SizedBox(height: 6),
                    Text(
                      qrCodeText,
                      style: const TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isOffline
                    ? 'Guardado en almacenamiento local (Modo Offline)'
                    : 'Muestra este código QR en la caja registradora para recoger tu pedido.',
                style: const TextStyle(color: Colors.white54, fontSize: 11),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC5A059),
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                Navigator.pop(context);
                setState(() {});
              },
              child: const Text('ACEPTAR Y CERRAR', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = CartService.items;
    final total = CartService.getTotalPrice();

    return Scaffold(
      backgroundColor: const Color(0xFF121214),
      appBar: AppBar(
        title: const Text('Pedidos'),
        backgroundColor: const Color(0xFF1E1E24),
        actions: [
          if (cartItems.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              onPressed: _clearOrder,
              tooltip: 'Vaciar pedido',
            ),
        ],
      ),
      body: cartItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.shopping_bag_outlined, size: 70, color: Colors.white24),
                  SizedBox(height: 16),
                  Text(
                    'No hay artículos en tu pedido',
                    style: TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Escanea etiquetas en tienda física para agregarlos.',
                    style: TextStyle(color: Colors.white38, fontSize: 13),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E1E24),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFF26262E),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.fitness_center, color: Color(0xFFC5A059), size: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.product.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '\$${item.product.finalPrice.toStringAsFixed(2)} MXN (Stock: ${item.product.stockQuantity})',
                                    style: const TextStyle(color: Color(0xFFC5A059), fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.remove_circle_outline, color: Colors.white54, size: 20),
                                  onPressed: () async {
                                    await CartService.updateQuantity(item.product.id, item.quantity - 1);
                                    setState(() {});
                                  },
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Text(
                                    '${item.quantity}',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  padding: EdgeInsets.zero,
                                  icon: Icon(
                                    Icons.add_circle_outline,
                                    color: item.quantity < item.product.stockQuantity ? const Color(0xFFC5A059) : Colors.white24,
                                    size: 20,
                                  ),
                                  onPressed: item.quantity < item.product.stockQuantity
                                      ? () async {
                                          final messenger = ScaffoldMessenger.of(context);
                                          final res = await CartService.updateQuantity(item.product.id, item.quantity + 1);
                                          if (res['success'] != true && mounted) {
                                            messenger.showSnackBar(
                                              SnackBar(content: Text(res['message']), backgroundColor: Colors.redAccent),
                                            );
                                          }
                                          setState(() {});
                                        }
                                      : null,
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E1E24),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('TOTAL ESTIMADO', style: TextStyle(color: Colors.white70, fontSize: 14)),
                          Text(
                            '\$${total.toStringAsFixed(2)} MXN',
                            style: const TextStyle(
                              color: Color(0xFFC5A059),
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFC5A059),
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          onPressed: _isProcessing ? null : _handleCheckout,
                          child: _isProcessing
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2),
                                )
                              : const Text('FINALIZAR COMPRA EN SUCURSAL', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
