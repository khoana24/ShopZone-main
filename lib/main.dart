import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'utils/theme.dart';
import 'providers/auth_provider.dart' as app_auth;
import 'providers/product_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/order_provider.dart';
import 'providers/chat_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'services/notification_service.dart';
import 'services/seed_service.dart';

import 'firebase_options.dart';

/// Entry point of the ShopZone app
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize local notifications
  await NotificationService.initialize();

  // Uncomment to seed products into Firestore (run once, then comment out)
  await SeedService().seedProducts();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Wrap the app with MultiProvider for state management
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => app_auth.AuthProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        
        // 1. Khởi tạo và cập nhật CartProvider đảm bảo an toàn Null Safety
        ChangeNotifierProxyProvider<app_auth.AuthProvider, CartProvider>(
          create: (_) => CartProvider(),
          update: (_, auth, previousCart) {
            final cart = previousCart ?? CartProvider();
            if (auth.userId.isEmpty) {
              cart.clearState();
            } else {
              cart.setUser(auth.userId);
            }
            return cart;
          },
        ),
        
        // 2. Khởi tạo và cập nhật OrderProvider đảm bảo an toàn Null Safety
        ChangeNotifierProxyProvider<app_auth.AuthProvider, OrderProvider>(
          create: (_) => OrderProvider(),
          update: (_, auth, previousOrder) {
            final order = previousOrder ?? OrderProvider();
            if (auth.userId.isEmpty) {
              order.clearState();
            } else {
              order.setUser(auth.userId);
            }
            return order;
          },
        ),
        
        ChangeNotifierProvider(create: (_) => ChatProvider()),
        
        // 3. Khởi tạo và cập nhật NotificationProvider đảm bảo an toàn Null Safety
        ChangeNotifierProxyProvider<app_auth.AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(),
          update: (_, auth, previousNotif) {
            final notif = previousNotif ?? NotificationProvider();
            if (auth.userId.isEmpty) {
              notif.clearState();
            } else {
              notif.setUser(auth.userId);
            }
            return notif;
          },
        ),
      ],
      child: MaterialApp(
        title: 'ShopZone',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const AuthWrapper(),
      ),
    );
  }
}

/// Wrapper that redirects to Login or Home based on auth state
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Show loading while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.surface,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // App logo
                  _AppLogo(),
                  SizedBox(height: 24),
                  CircularProgressIndicator(color: AppColors.primary),
                ],
              ),
            ),
          );
        }

        // Logic điều hướng dựa trên dữ liệu Stream của Firebase Auth
        if (snapshot.hasData && snapshot.data != null) {
          return const HomeScreen();
        }

        // Not logged in — show login screen
        return const LoginScreen();
      },
    );
  }
}

/// App logo widget for splash/loading
class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: const Icon(
        Icons.shopping_bag_rounded,
        color: Colors.white,
        size: 40,
      ),
    );
  }
}