import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/product.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/product_service.dart';
import '../utils/validators.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  bool _isLoading = false;
  List<User> _usersList = [];
  List<Map<String, dynamic>> _ordersList = [];
  String _userSearchQuery = '';
  String _orderSearchQuery = '';

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    setState(() => _isLoading = true);
    await ProductService.loadProductsFromDb();
    final users = await AuthService.getRegisteredUsers();
    final orders = await ApiService.fetchAllOrdersFromDb();

    if (mounted) {
      setState(() {
        _usersList = users;
        _ordersList = orders ?? [
          {
            'id': 1,
            'userId': 1,
            'userEmail': 'admin@gmail.com',
            'totalAmount': 1170.00,
            'status': 'COMPLETED',
            'createdAt': '2026-12-01T13:30:00Z',
            'items': [
              {'id': 1, 'productId': 'CREATINA', 'productName': 'Creatina Monohidratada Valhalla 500g', 'unitPrice': 585.00, 'quantity': 2}
            ]
          }
        ];
        _isLoading = false;
      });
    }
  }

  void _handleLogout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  void _showOrderReceiptModal(Map<String, dynamic> order) {
    final orderId = order['id'];
    final userEmail = order['userEmail'] ?? 'invitado@valkiric.com';
    final double total = (order['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final String qrCodeText = 'VK-ORDER-$orderId';
    final rawItems = (order['items'] as List<dynamic>?) ?? [];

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
            const Icon(Icons.receipt_long, color: Color(0xFFC5A059), size: 36),
            const SizedBox(height: 6),
            const Text(
              'COMPROBANTE DE VENTA EN SUCURSAL',
              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              'FOLIO: #$orderId • $userEmail',
              style: const TextStyle(color: Color(0xFFC5A059), fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF121214),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    ...rawItems.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${item['quantity']}x ${item['productName'] ?? item['productId']}',
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '\$${((item['unitPrice'] as num) * (item['quantity'] as num)).toStringAsFixed(2)}',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    )),
                    const Divider(color: Colors.white24, height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL:', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                        Text(
                          '\$${total.toStringAsFixed(2)} MXN',
                          style: const TextStyle(color: Color(0xFFC5A059), fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: 180,
                height: 180,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: QrImageView(
                  data: qrCodeText,
                  version: QrVersions.auto,
                  size: 160.0,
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
              const SizedBox(height: 8),
              Text(
                qrCodeText,
                style: const TextStyle(color: Color(0xFFC5A059), fontSize: 11, fontWeight: FontWeight.bold),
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
              onPressed: () => Navigator.pop(context),
              child: const Text('CERRAR', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  void _showProductQrDialog(Product prod) {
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

  void _showAddProductDialog() {
    final idController = TextEditingController();
    final nameController = TextEditingController();
    final categoryController = TextEditingController();
    final priceController = TextEditingController();
    final discountController = TextEditingController(text: '0');
    final stockController = TextEditingController(text: '15');
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E24),
        title: const Text(
          'AGREGAR NUEVO PRODUCTO',
          style: TextStyle(color: Color(0xFFC5A059), fontSize: 16, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogField(idController, 'Código/ID (ej: BCAA)'),
              const SizedBox(height: 10),
              _buildDialogField(nameController, 'Nombre del Producto'),
              const SizedBox(height: 10),
              _buildDialogField(categoryController, 'Categoría'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _buildDialogField(priceController, 'Precio (\$ MXN)', keyboardType: TextInputType.number)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildDialogField(stockController, 'Stock Inicial', keyboardType: TextInputType.number)),
                ],
              ),
              const SizedBox(height: 10),
              _buildDialogField(discountController, 'Descuento %', keyboardType: TextInputType.number),
              const SizedBox(height: 10),
              _buildDialogField(descController, 'Descripción'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC5A059),
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              final id = idController.text.trim().toUpperCase();
              final name = nameController.text.trim();
              final category = categoryController.text.trim();
              final price = double.tryParse(priceController.text.trim()) ?? 0.0;
              final discount = int.tryParse(discountController.text.trim()) ?? 0;
              final stock = int.tryParse(stockController.text.trim()) ?? 15;
              final desc = descController.text.trim();

              if (id.isEmpty || name.isEmpty || price <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Por favor completa el ID, Nombre y un Precio válido (>0)'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
                return;
              }

              final newProd = Product(
                id: id,
                name: name,
                category: category.isEmpty ? 'General' : category,
                price: price,
                discount: discount,
                description: desc,
                stockQuantity: stock,
                inStock: stock > 0,
              );

              await ProductService.updateProduct(newProd);

              if (!context.mounted) return;
              final messenger = ScaffoldMessenger.of(context);
              Navigator.pop(context);
              setState(() {});

              messenger.showSnackBar(
                SnackBar(
                  content: Text('Producto "$name" registrado exitosamente ($stock un. en stock)'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _showEditProductDialog(Product prod) {
    final nameController = TextEditingController(text: prod.name);
    final categoryController = TextEditingController(text: prod.category);
    final priceController = TextEditingController(text: prod.price.toStringAsFixed(2));
    final discountController = TextEditingController(text: prod.discount.toString());
    final stockController = TextEditingController(text: prod.stockQuantity.toString());
    final descController = TextEditingController(text: prod.description);
    bool inStockVal = prod.inStock;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E24),
          title: Row(
            children: [
              const Icon(Icons.edit_note, color: Color(0xFFC5A059), size: 24),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'EDITAR INVENTARIO (${prod.id})',
                  style: const TextStyle(color: Color(0xFFC5A059), fontSize: 14, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Botón Generar / Ver Código QR
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF26262E),
                    foregroundColor: const Color(0xFFC5A059),
                    side: const BorderSide(color: Color(0xFFC5A059)),
                    minimumSize: const Size(double.infinity, 42),
                  ),
                  onPressed: () {
                    final nav = Navigator.of(context);
                    nav.pop();
                    Future.microtask(() {
                      if (mounted) _showProductQrDialog(prod);
                    });
                  },
                  icon: const Icon(Icons.qr_code_2, size: 20),
                  label: const Text('VER CÓDIGO QR ESCANEABLE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                const SizedBox(height: 14),

                _buildDialogField(nameController, 'Nombre del Producto'),
                const SizedBox(height: 10),
                _buildDialogField(categoryController, 'Categoría'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _buildDialogField(priceController, 'Precio (\$ MXN)', keyboardType: TextInputType.number)),
                    const SizedBox(width: 8),
                    Expanded(child: _buildDialogField(discountController, 'Descuento %', keyboardType: TextInputType.number)),
                  ],
                ),
                const SizedBox(height: 12),

                // Control del Stock Total
                const Text(
                  'UNIDADES EN STOCK EN INVENTARIO:',
                  style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF121214),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.white70, size: 22),
                        onPressed: () {
                          final current = int.tryParse(stockController.text.trim()) ?? 0;
                          if (current > 0) {
                            final next = current - 1;
                            stockController.text = next.toString();
                            setDialogState(() {
                              if (next == 0) inStockVal = false;
                            });
                          }
                        },
                      ),
                      Expanded(
                        child: TextField(
                          controller: stockController,
                          keyboardType: TextInputType.number,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFC5A059), fontWeight: FontWeight.bold, fontSize: 18),
                          decoration: const InputDecoration(border: InputBorder.none),
                          onChanged: (val) {
                            final n = int.tryParse(val.trim()) ?? 0;
                            setDialogState(() {
                              inStockVal = n > 0;
                            });
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline, color: Color(0xFFC5A059), size: 22),
                        onPressed: () {
                          final current = int.tryParse(stockController.text.trim()) ?? 0;
                          final next = current + 1;
                          stockController.text = next.toString();
                          setDialogState(() {
                            inStockVal = true;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('DISPONIBLE EN TIENDA:', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Switch(
                      value: inStockVal,
                      activeThumbColor: const Color(0xFFC5A059),
                      onChanged: (val) {
                        setDialogState(() {
                          inStockVal = val;
                          if (!val) {
                            stockController.text = '0';
                          } else if ((int.tryParse(stockController.text.trim()) ?? 0) == 0) {
                            stockController.text = '15';
                          }
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildDialogField(descController, 'Descripción'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC5A059),
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                final name = nameController.text.trim();
                final category = categoryController.text.trim();
                final price = double.tryParse(priceController.text.trim()) ?? prod.price;
                final discount = int.tryParse(discountController.text.trim()) ?? prod.discount;
                final stock = int.tryParse(stockController.text.trim()) ?? 0;
                final desc = descController.text.trim();

                if (name.isEmpty || price <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Por favor ingresa un nombre y precio válido (>0)'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                  return;
                }

                final updatedProd = Product(
                  id: prod.id,
                  name: name,
                  category: category.isEmpty ? prod.category : category,
                  price: price,
                  discount: discount,
                  description: desc,
                  stockQuantity: stock,
                  inStock: inStockVal && stock > 0,
                );

                final nav = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                await ProductService.updateProduct(updatedProd);

                nav.pop();
                if (mounted) setState(() {});

                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Inventario de "${updatedProd.name}" actualizado ($stock un. en stock)'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
              child: const Text('Guardar Cambios'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddUserDialog() {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = 'client';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E24),
          title: const Text(
            'REGISTRAR NUEVO USUARIO',
            style: TextStyle(color: Color(0xFFC5A059), fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: nameController,
                    validator: FormValidators.validateName,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Nombre Completo',
                      labelStyle: TextStyle(color: Colors.white60, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF121214),
                      border: OutlineInputBorder(borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailController,
                    validator: FormValidators.validateEmail,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo Electrónico',
                      labelStyle: TextStyle(color: Colors.white60, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF121214),
                      border: OutlineInputBorder(borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: passwordController,
                    validator: FormValidators.validatePassword,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Contraseña (ej: Valkiric1)',
                      labelStyle: TextStyle(color: Colors.white60, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF121214),
                      border: OutlineInputBorder(borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Rol a Asignar:',
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Cliente')),
                          selected: selectedRole == 'client',
                          selectedColor: const Color(0xFFC5A059),
                          backgroundColor: const Color(0xFF121214),
                          labelStyle: TextStyle(
                            color: selectedRole == 'client' ? Colors.black : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onSelected: (selected) {
                            if (selected) setDialogState(() => selectedRole = 'client');
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          label: const Center(child: Text('Admin')),
                          selected: selectedRole == 'admin',
                          selectedColor: const Color(0xFFC5A059),
                          backgroundColor: const Color(0xFF121214),
                          labelStyle: TextStyle(
                            color: selectedRole == 'admin' ? Colors.black : Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                          onSelected: (selected) {
                            if (selected) setDialogState(() => selectedRole = 'admin');
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFC5A059),
                foregroundColor: Colors.black,
              ),
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  final result = await AuthService.createUserByAdmin(
                    nameController.text.trim(),
                    emailController.text.trim(),
                    passwordController.text,
                    selectedRole,
                  );

                  if (!context.mounted) return;
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);
                  await _refreshData();

                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(result['message'] ?? 'Usuario creado'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Crear Usuario'),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleUserRole(User u) async {
    final newRole = u.role.toLowerCase() == 'admin' ? 'client' : 'admin';
    final success = await AuthService.updateUserRole(u.id, newRole);

    if (success) {
      await _refreshData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Rol de "${u.name}" cambiado a ${newRole.toUpperCase()}'),
          backgroundColor: newRole == 'admin' ? Colors.amber[800] : Colors.blueAccent,
        ),
      );
    }
  }

  Widget _buildDialogField(TextEditingController controller, String label, {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
        filled: true,
        fillColor: const Color(0xFF121214),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final products = ProductService.getAllProducts();
    final outOfStockCount = products.where((p) => !p.inStock).length;

    final filteredUsers = _usersList.where((u) {
      final q = _userSearchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return u.name.toLowerCase().contains(q) || u.email.toLowerCase().contains(q);
    }).toList();

    final filteredOrders = _ordersList.where((order) {
      final q = _orderSearchQuery.trim().toLowerCase();
      if (q.isEmpty) return true;

      final folioMatch = '#${order['id']}'.toLowerCase().contains(q) || 'vk-order-${order['id']}'.toLowerCase().contains(q);
      final emailMatch = (order['userEmail'] as String?)?.toLowerCase().contains(q) ?? false;
      final rawItems = (order['items'] as List<dynamic>?) ?? [];
      final itemMatch = rawItems.any((i) => (i['productName'] as String?)?.toLowerCase().contains(q) ?? false);

      return folioMatch || emailMatch || itemMatch;
    }).toList();

    final double totalVentasSum = _ordersList.fold(0.0, (sum, o) => sum + ((o['totalAmount'] as num?)?.toDouble() ?? 0.0));
    final double avgTicket = _ordersList.isNotEmpty ? totalVentasSum / _ordersList.length : 0.0;

    final adminCount = _usersList.where((u) => u.role.toLowerCase() == 'admin').length;
    final clientCount = _usersList.where((u) => u.role.toLowerCase() == 'client').length;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: const Color(0xFF121214),
        appBar: AppBar(
          title: const Text('PANEL ADMINISTRADOR'),
          backgroundColor: const Color(0xFF1E1E24),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.storefront, color: Color(0xFFC5A059)),
              tooltip: 'Ir a Tienda Cliente',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.logout, color: Colors.white54),
              tooltip: 'Cerrar Sesión',
              onPressed: _handleLogout,
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Color(0xFFC5A059),
            labelColor: Color(0xFFC5A059),
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Inventario'),
              Tab(icon: Icon(Icons.receipt_long_outlined), text: 'Pedidos'),
              Tab(icon: Icon(Icons.group_outlined), text: 'Usuarios'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: INVENTARIO Y PRODUCTOS
            RefreshIndicator(
              color: const Color(0xFFC5A059),
              backgroundColor: const Color(0xFF1E1E24),
              onRefresh: _refreshData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Admin Profile Banner
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E24),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFC5A059), width: 1.5),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 22,
                          backgroundColor: Color(0xFFC5A059),
                          child: Icon(Icons.admin_panel_settings, color: Colors.black, size: 26),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.name ?? 'Administrador Valkiric',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${user?.email} • ROL: ADMINISTRADOR',
                                style: const TextStyle(color: Color(0xFFC5A059), fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (_isLoading) const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: LinearProgressIndicator(color: Color(0xFFC5A059), backgroundColor: Colors.transparent),
                  ),
                  const SizedBox(height: 20),

                  // Metrics Cards Row
                  Row(
                    children: [
                      Expanded(child: _buildMetricCard('VENTAS EST.', '\$8,950.00', Icons.attach_money, Colors.greenAccent)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMetricCard('PEDIDOS', '${_ordersList.length}', Icons.receipt_long, const Color(0xFFC5A059))),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMetricCard('AGOTADOS', '$outOfStockCount', Icons.warning_amber, Colors.redAccent)),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Products Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'GESTIÓN DE INVENTARIO (${products.length})',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1),
                      ),
                      TextButton.icon(
                        onPressed: _showAddProductDialog,
                        icon: const Icon(Icons.add, color: Color(0xFFC5A059), size: 18),
                        label: const Text('NUEVO', style: TextStyle(color: Color(0xFFC5A059), fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // Product List
                  ...products.map((prod) => _buildAdminProductTile(prod)),
                ],
              ),
            ),

            // TAB 2: GESTIÓN DE PEDIDOS Y VENTAS
            RefreshIndicator(
              color: const Color(0xFFC5A059),
              backgroundColor: const Color(0xFF1E1E24),
              onRefresh: _refreshData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Order Metrics Cards
                  Row(
                    children: [
                      Expanded(child: _buildMetricCard('VENTAS TOTALES', '\$${totalVentasSum.toStringAsFixed(2)}', Icons.attach_money, Colors.greenAccent)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMetricCard('PEDIDOS', '${_ordersList.length}', Icons.receipt_long, const Color(0xFFC5A059))),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMetricCard('PROMEDIO', '\$${avgTicket.toStringAsFixed(2)}', Icons.analytics_outlined, Colors.lightBlueAccent)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Header
                  const Text(
                    'HISTORIAL DE VENTAS Y PEDIDOS',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1),
                  ),

                  const SizedBox(height: 14),

                  // Search Field for Orders
                  TextField(
                    onChanged: (val) => setState(() => _orderSearchQuery = val),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Buscar por Folio (#15), correo o producto...',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      prefixIcon: const Icon(Icons.search, color: Color(0xFFC5A059), size: 20),
                      filled: true,
                      fillColor: const Color(0xFF1E1E24),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Order List
                  if (filteredOrders.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text(
                          'No se encontraron pedidos.',
                          style: TextStyle(color: Colors.white38, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ...filteredOrders.map((order) => _buildOrderTile(order)),
                ],
              ),
            ),

            // TAB 3: GESTIÓN DE USUARIOS
            RefreshIndicator(
              color: const Color(0xFFC5A059),
              backgroundColor: const Color(0xFF1E1E24),
              onRefresh: _refreshData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // User Metrics Cards Row
                  Row(
                    children: [
                      Expanded(child: _buildMetricCard('TOTAL USUARIOS', '${_usersList.length}', Icons.people, const Color(0xFFC5A059))),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMetricCard('ADMINS', '$adminCount', Icons.security, Colors.amberAccent)),
                      const SizedBox(width: 10),
                      Expanded(child: _buildMetricCard('CLIENTES', '$clientCount', Icons.person_outline, Colors.lightBlueAccent)),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Header and Add User Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'GESTIÓN DE USUARIOS',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 1),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFC5A059),
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        ),
                        onPressed: _showAddUserDialog,
                        icon: const Icon(Icons.person_add, size: 16),
                        label: const Text('NUEVO USUARIO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Search Field
                  TextField(
                    onChanged: (val) => setState(() => _userSearchQuery = val),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Buscar por nombre o correo...',
                      hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                      prefixIcon: const Icon(Icons.search, color: Color(0xFFC5A059), size: 20),
                      filled: true,
                      fillColor: const Color(0xFF1E1E24),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Users List
                  if (filteredUsers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text(
                          'No se encontraron usuarios.',
                          style: TextStyle(color: Colors.white38, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ...filteredUsers.map((u) => _buildUserTile(u)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildOrderTile(Map<String, dynamic> order) {
    final orderId = order['id'];
    final userEmail = order['userEmail'] ?? 'invitado@valkiric.com';
    final totalAmount = (order['totalAmount'] as num?)?.toDouble() ?? 0.0;
    final rawItems = (order['items'] as List<dynamic>?) ?? [];
    final itemsCount = rawItems.fold(0, (sum, i) => sum + ((i['quantity'] as num?)?.toInt() ?? 1));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC5A059).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFC5A059)),
                    ),
                    child: Text(
                      'FOLIO: #$orderId',
                      style: const TextStyle(color: Color(0xFFC5A059), fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.green),
                    ),
                    child: const Text(
                      'COMPLETADO',
                      style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 10),
                    ),
                  ),
                ],
              ),
              Text(
                '\$${totalAmount.toStringAsFixed(2)} MXN',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'USUARIO: $userEmail',
            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            'PRODUCTOS ($itemsCount unidades): ${rawItems.map((i) => "${i['quantity']}x ${i['productName'] ?? i['productId']}").join(', ')}',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFC5A059),
                side: const BorderSide(color: Color(0xFFC5A059)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => _showOrderReceiptModal(order),
              icon: const Icon(Icons.qr_code_2, size: 18),
              label: const Text('VER TICKET QR DE COMPRA', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminProductTile(Product prod) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: prod.inStock ? Colors.white12 : Colors.redAccent.withValues(alpha: 0.5)),
      ),
      child: ListTile(
        onTap: () => _showEditProductDialog(prod),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF26262E),
          child: Text(
            prod.id.substring(0, prod.id.length > 3 ? 3 : prod.id.length),
            style: const TextStyle(color: Color(0xFFC5A059), fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          prod.name,
          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${prod.category} • \$${prod.price} MXN • Stock: ${prod.stockQuantity} un.',
          style: TextStyle(
            color: prod.inStock ? Colors.white54 : Colors.redAccent,
            fontSize: 11,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.qr_code_2, color: Color(0xFFC5A059), size: 22),
              onPressed: () => _showProductQrDialog(prod),
              tooltip: 'Ver Código QR escaneable',
            ),
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.white54, size: 20),
              onPressed: () => _showEditProductDialog(prod),
              tooltip: 'Editar inventario',
            ),
            Switch(
              value: prod.inStock,
              activeThumbColor: const Color(0xFFC5A059),
              onChanged: (val) async {
                setState(() {
                  prod.inStock = val;
                });
                await ProductService.updateProduct(prod);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Stock de "${prod.name}" actualizado a ${val ? "Disponible (${prod.stockQuantity} un.)" : "Agotado"}'),
                    duration: const Duration(seconds: 1),
                    backgroundColor: val ? Colors.green : Colors.redAccent,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserTile(User userItem) {
    final isAdmin = userItem.role.toLowerCase() == 'admin';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isAdmin ? const Color(0xFFC5A059).withValues(alpha: 0.4) : Colors.white10,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: isAdmin ? const Color(0xFFC5A059) : const Color(0xFF26262E),
          foregroundColor: isAdmin ? Colors.black : const Color(0xFFC5A059),
          child: Icon(isAdmin ? Icons.admin_panel_settings : Icons.person_outline),
        ),
        title: Text(
          userItem.name,
          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              userItem.email,
              style: const TextStyle(color: Colors.white54, fontSize: 11),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isAdmin ? const Color(0xFFC5A059).withValues(alpha: 0.2) : Colors.blue.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: isAdmin ? const Color(0xFFC5A059) : Colors.blue,
                ),
              ),
              child: Text(
                isAdmin ? 'ADMINISTRADOR' : 'CLIENTE',
                style: TextStyle(
                  color: isAdmin ? const Color(0xFFC5A059) : Colors.lightBlueAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        trailing: Tooltip(
          message: isAdmin ? 'Cambiar a Cliente' : 'Promover a Administrador',
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isAdmin ? Colors.blueGrey[800] : const Color(0xFFC5A059),
              foregroundColor: isAdmin ? Colors.white : Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            onPressed: () => _toggleUserRole(userItem),
            child: Text(
              isAdmin ? 'Demoler a Cliente' : 'Hacer Admin',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}
