import 'package:flutter/material.dart';
import 'config/api_config.dart';
import 'screens/admin_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/cart_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiConfig.loadSavedBaseUrl();
  await AuthService.loadUserSession();
  await CartService.loadCartFromCache();
  runApp(const ValkiricApp());
}

class ValkiricApp extends StatelessWidget {
  const ValkiricApp({super.key});

  @override
  Widget build(BuildContext context) {
    Widget initialHome = const LoginScreen();
    if (AuthService.isLoggedIn) {
      if (AuthService.currentUser?.role.toLowerCase() == 'admin') {
        initialHome = const AdminScreen();
      } else {
        initialHome = const HomeScreen();
      }
    }

    return MaterialApp(
      title: 'Valkiric Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121214),
        primaryColor: const Color(0xFFC5A059),
      ),
      home: initialHome,
    );
  }
}
