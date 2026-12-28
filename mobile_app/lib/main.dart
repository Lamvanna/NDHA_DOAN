import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_theme.dart';
import 'services/api_service.dart';
import 'providers/auth_provider.dart';
import 'providers/food_provider.dart';
import 'providers/favorite_provider.dart';
import 'providers/recognition_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/main_navigation_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Cap decoded image cache to 100 MB / 200 entries for smooth 60/120Hz scrolling without OOM
  PaintingBinding.instance.imageCache.maximumSizeBytes = 100 << 20;
  PaintingBinding.instance.imageCache.maximumSize = 200;
  runApp(const MekongFoodApp());
}

class MekongFoodApp extends StatelessWidget {
  const MekongFoodApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Shared ApiService instance
    final apiService = ApiService();

    return MultiProvider(
      providers: [
        Provider<ApiService>.value(value: apiService),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider(apiService)),
        ChangeNotifierProvider(create: (_) => FoodProvider(apiService)),
        ChangeNotifierProvider(create: (_) => FavoriteProvider(apiService)),
        ChangeNotifierProvider(create: (_) => RecognitionProvider(apiService)),
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(apiService),
          update: (_, auth, notif) {
            final provider = notif ?? NotificationProvider(apiService);
            provider.syncUser(auth.currentUser?.id);
            return provider;
          },
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'Mekong Food AI',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeProvider.themeMode,
            home: const SplashScreen(),
            routes: {
              '/main': (_) => const MainNavigationScreen(),
            },
          );
        },
      ),
    );
  }
}
