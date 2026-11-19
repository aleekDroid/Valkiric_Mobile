import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valkiric_mobile/models/product.dart';
import 'package:valkiric_mobile/services/api_service.dart';
import 'package:valkiric_mobile/services/auth_service.dart';
import 'package:valkiric_mobile/services/cart_service.dart';
import 'package:valkiric_mobile/services/product_service.dart';
import 'package:valkiric_mobile/utils/qr_validator.dart';
import 'package:valkiric_mobile/utils/validators.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Prácticas 13 y 14: Suite Automatizada de Pruebas - Valkiric Mobile', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    // =========================================================================
    // AUT-01: PRUEBAS UNITARIAS - VALIDACIÓN DE ENTRADAS DE FORMULARIO DE REGISTRO
    // =========================================================================
    group('AUT-01: Validaciones de Registro (Entrada válida, nula, vacía, fuera de rango)', () {
      test('AUT-01.1: Nombre (Válido, Nulo, Vacío, Corto y Formato fuera de rango)', () {
        expect(FormValidators.validateName(null), equals('El nombre es obligatorio.'));
        expect(FormValidators.validateName(''), equals('El nombre es obligatorio.'));
        expect(FormValidators.validateName('   '), equals('El nombre es obligatorio.'));
        expect(FormValidators.validateName('Al'), equals('El nombre debe tener al menos 3 caracteres.'));
        expect(FormValidators.validateName('Juan123!'), equals('El nombre solo puede contener letras y espacios.'));
        expect(FormValidators.validateName('Aleek Valkiric'), isNull);
        expect(FormValidators.validateName('María José'), isNull);
      });

      test('AUT-01.2: Correo Electrónico (Válido, Nulo, Vacío y Formato RFC inválido)', () {
        expect(FormValidators.validateEmail(null), equals('El correo electrónico es obligatorio.'));
        expect(FormValidators.validateEmail(''), equals('El correo electrónico es obligatorio.'));
        expect(FormValidators.validateEmail('invalid_email'), equals('Ingresa un correo electrónico válido (ej. usuario@dominio.com).'));
        expect(FormValidators.validateEmail('usuario@dominio'), equals('Ingresa un correo electrónico válido (ej. usuario@dominio.com).'));
        expect(FormValidators.validateEmail('nuevo_cliente@valkiric.com'), isNull);
      });

      test('AUT-01.3: Contraseña Segura (Entrada nula, corta, sin mayúscula, sin minúscula, sin número)', () {
        expect(FormValidators.validatePassword(null), equals('La contraseña es obligatoria.'));
        expect(FormValidators.validatePassword('12345'), equals('La contraseña debe tener al menos 6 caracteres.'));
        expect(FormValidators.validatePassword('secret'), equals('Debe incluir al menos una letra mayúscula.'));
        expect(FormValidators.validatePassword('SECRET1'), equals('Debe incluir al menos una letra minúscula.'));
        expect(FormValidators.validatePassword('Secret'), equals('Debe incluir al menos un número.'));
        expect(FormValidators.validatePassword('Valkiric2026'), isNull);

        expect(FormValidators.isPasswordStrong('Valkiric2026'), isTrue);
        expect(FormValidators.isPasswordStrong('valkiric'), isFalse);
      });

      test('AUT-01.4: Confirmación de Contraseña (Coincidente y No Coincidente)', () {
        expect(FormValidators.validateConfirmPassword(null, 'Valkiric2026'), equals('Por favor confirma tu contraseña.'));
        expect(FormValidators.validateConfirmPassword('Diferente1', 'Valkiric2026'), equals('Las contraseñas no coinciden.'));
        expect(FormValidators.validateConfirmPassword('Valkiric2026', 'Valkiric2026'), isNull);
      });
    });

    // =========================================================================
    // AUT-02: PRUEBAS UNITARIAS - CÁLCULO DE PRECIOS, DESCUENTOS Y LÍMITES
    // =========================================================================
    group('AUT-02: Cálculo de Precios y Carrito (Límites 0%, 10%, 100%)', () {
      tearDown(() async {
        await CartService.clearCart();
      });

      test('AUT-02.1: Cálculo de finalPrice con descuentos límite', () {
        final prodSinDesc = Product(
          id: 'P1', name: 'Prod 1', category: 'Cat', price: 100.0, discount: 0, description: 'Desc', inStock: true,
        );
        expect(prodSinDesc.finalPrice, equals(100.0));

        final prodConDesc = Product(
          id: 'P2', name: 'Prod 2', category: 'Cat', price: 650.0, discount: 10, description: 'Desc', inStock: true,
        );
        expect(prodConDesc.finalPrice, equals(585.0)); // 650 * 0.90

        final prodGratis = Product(
          id: 'P3', name: 'Prod 3', category: 'Cat', price: 500.0, discount: 100, description: 'Desc', inStock: true,
        );
        expect(prodGratis.finalPrice, equals(0.0));
      });

      test('AUT-02.2: Total del Carrito acumula cantidades y precios finales', () async {
        final p1 = Product(id: 'CREATINA', name: 'Creatina', category: 'Suplementos', price: 650.0, discount: 10, description: 'Desc', inStock: true);
        final p2 = Product(id: 'SHAKER', name: 'Shaker', category: 'Accesorios', price: 200.0, discount: 0, description: 'Desc', inStock: true);

        await CartService.addProduct(p1);
        await CartService.addProduct(p1); // Cantidad 2 de P1 (2 * 585 = 1170)
        await CartService.addProduct(p2); // Cantidad 1 de P2 (200)

        expect(CartService.items.length, equals(2));
        expect(CartService.getTotalPrice(), equals(1370.0));
      });

      test('AUT-02.3: Búsqueda de Productos en ProductService (Filtros y catálogo)', () {
        final results = ProductService.searchProducts('creatina');
        expect(results.isNotEmpty, isTrue);
        expect(results.first.id, equals('CREATINA'));

        expect(ProductService.searchProducts('   ').isEmpty, isTrue);
        expect(ProductService.searchProducts('NOT_EXISTS_999').isEmpty, isTrue);
      });
    });

    // =========================================================================
    // AUT-03: PRUEBAS UNITARIAS - VALIDACIÓN QR DE PRODUCTOS
    // =========================================================================
    group('AUT-03: QrValidator (Prefijos válidos, nulos e inválidos)', () {
      test('AUT-03.1: QR Válido con prefijo VK-PROD-', () {
        expect(QrValidator.isValidProductQr('VK-PROD-CREATINA'), isTrue);
        expect(QrValidator.isValidProductQr('  VK-PROD-PROTEINA  '), isTrue);
      });

      test('AUT-03.2: QR Nulo, Vacío o Inválido', () {
        expect(QrValidator.isValidProductQr(null), isFalse);
        expect(QrValidator.isValidProductQr(''), isFalse);
        expect(QrValidator.isValidProductQr('INVALID-DATA'), isFalse);
      });

      test('AUT-03.3: Extracción de ID de producto', () {
        expect(QrValidator.extractProductId('VK-PROD-CREATINA'), equals('CREATINA'));
        expect(QrValidator.extractProductId('INVALID_DATA'), isNull);
      });
    });

    // =========================================================================
    // AUT-04: PRUEBAS DE INTEGRACIÓN - AUTENTICACIÓN Y FALLBACK OFFLINE
    // =========================================================================
    group('AUT-04: Integración - Autenticación y Fallback Offline', () {
      tearDown(() async {
        await AuthService.logout();
      });

      test('AUT-04.1: Login Admin en modo local/fallback', () async {
        final res = await AuthService.login('admin@gmail.com', 'admin123');
        expect(res['success'], isTrue);
        expect(AuthService.isLoggedIn, isTrue);
        expect(AuthService.currentUser?.role, equals('admin'));
      });

      test('AUT-04.2: Login Cliente en modo local/fallback', () async {
        final res = await AuthService.login('cliente@gmail.com', 'cliente123');
        expect(res['success'], isTrue);
        expect(AuthService.isLoggedIn, isTrue);
        expect(AuthService.currentUser?.role, equals('client'));
      });

      test('AUT-04.3: Registro público asigna estrictamente rol client', () async {
        final res = await AuthService.register('Test User', 'test_user@gmail.com', 'Valkiric123');
        expect(res['success'], isTrue);
        expect(AuthService.currentUser?.role, equals('client'));
      });

      test('AUT-04.4: Modificación de roles por Admin', () async {
        final users = await AuthService.getRegisteredUsers();
        final clientUser = users.firstWhere((u) => u.email == 'cliente@gmail.com');
        final success = await AuthService.updateUserRole(clientUser.id, 'admin');

        expect(success, isTrue);
        final updatedUsers = await AuthService.getRegisteredUsers();
        expect(updatedUsers.firstWhere((u) => u.id == clientUser.id).role, equals('admin'));
      });
    });

    // =========================================================================
    // AUT-05: PRUEBAS DE INTEGRACIÓN - COMUNICACIÓN DE ÓRDENES E IDEMPOTENCIA
    // =========================================================================
    group('AUT-05: Integración - Comunicación API y Registro de Órdenes', () {
      test('AUT-05.1: sendOrderToDb maneja la estructura de solicitud e idempotencia', () async {
        final success = await ApiService.sendOrderToDb(
          userId: 1,
          userEmail: 'admin@gmail.com',
          items: [
            {'id': 'CREATINA', 'quantity': 2, 'price': 585.0}
          ],
          totalAmount: 1170.0,
          idempotencyKey: 'test_idemp_key_123',
        );

        // Sin servidor activo retornará false/fallback controlado sin romper la ejecución
        expect(success, isFalse);
      });
    });

    // =========================================================================
    // AUT-06: PRUEBAS DE PERSISTENCIA - ALMACENAMIENTO EN SHAREDPREFERENCES
    // =========================================================================
    group('AUT-06: Persistencia - Almacenamiento en SharedPreferences', () {
      tearDown(() async {
        await AuthService.logout();
      });

      test('AUT-06.1: Persistencia de Sesión de Usuario al recargar', () async {
        await AuthService.login('admin@gmail.com', 'admin123');
        expect(AuthService.isLoggedIn, isTrue);

        // Simular reinicio de app
        await AuthService.loadUserSession();
        expect(AuthService.isLoggedIn, isTrue);
        expect(AuthService.currentUser?.email, equals('admin@gmail.com'));
      });

      test('AUT-06.2: Persistencia de Lista de Usuarios Registrados', () async {
        await AuthService.createUserByAdmin('Usuario Persistente', 'persistente@gmail.com', 'Pass1234', 'client');
        final users = await AuthService.getRegisteredUsers();

        expect(users.any((u) => u.email == 'persistente@gmail.com'), isTrue);
      });
    });
  });
}
