import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:valkiric_mobile/models/product.dart';
import 'package:valkiric_mobile/services/cart_service.dart';
import 'package:valkiric_mobile/services/product_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Práctica 12 - Profiling y Diagnóstico de Rendimiento Mobile', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('PROFILING-01: Medición de RAM, CPU y Tiempos de Operación Críticos', () async {
      final initialRamMb = (ProcessInfo.currentRss / (1024 * 1024)).toStringAsFixed(2);
      // ignore: avoid_print
      print('[PROFILING] Memoria RAM Inicial: $initialRamMb MB');

      // 1. Operación de Consulta Repetida (Búsquedas intensivas)
      final stopwatchQuery = Stopwatch()..start();
      for (int i = 0; i < 500; i++) {
        ProductService.searchProducts('creatina');
        ProductService.searchProducts('proteina');
        ProductService.searchProducts('accesorios');
      }
      stopwatchQuery.stop();
      // ignore: avoid_print
      print('[PER-03] Consulta repetida (500 iteraciones): ${stopwatchQuery.elapsedMilliseconds} ms');

      // 2. Operación de Escritura y Proceso de Pedido
      final stopwatchWrite = Stopwatch()..start();
      final p1 = Product(id: 'CREATINA', name: 'Creatina', category: 'Suplementos', price: 650.0, discount: 10, description: 'Desc', inStock: true);
      for (int i = 0; i < 100; i++) {
        await CartService.addProduct(p1);
      }
      final total = CartService.getTotalPrice();
      await CartService.clearCart();
      stopwatchWrite.stop();
      // ignore: avoid_print
      print('[PER-03] Escritura y Cálculo de Carrito (100 elementos): ${stopwatchWrite.elapsedMilliseconds} ms (Total: \$$total MXN)');

      // 3. Procesamiento Masivo de Datos (Filtrado y Deserialización de Catálogo)
      final stopwatchDataProc = Stopwatch()..start();
      final allProds = ProductService.getAllProducts();
      final offers = ProductService.getFeaturedOffers();
      stopwatchDataProc.stop();
      // ignore: avoid_print
      print('[PER-03] Procesamiento de Catálogo (${allProds.length} productos, ${offers.length} ofertas): ${stopwatchDataProc.elapsedMilliseconds} ms');

      // 4. Medición de Memoria Final
      final maxRamMb = (ProcessInfo.maxRss / (1024 * 1024)).toStringAsFixed(2);
      final finalRamMb = (ProcessInfo.currentRss / (1024 * 1024)).toStringAsFixed(2);
      // ignore: avoid_print
      print('[PER-02] Memoria RAM Máxima: $maxRamMb MB | Final: $finalRamMb MB');

      expect(stopwatchQuery.elapsedMilliseconds, lessThan(1000));
      expect(stopwatchWrite.elapsedMilliseconds, lessThan(1000));
      expect(stopwatchDataProc.elapsedMilliseconds, lessThan(500));
    });
  });
}
