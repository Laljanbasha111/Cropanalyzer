import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'theme/app_colors.dart';

/// Root application widget for Crop Analyzer.
/// Handles routing, theming, and authentication-based navigation.
class CropAnalyzerApp extends StatelessWidget {
  const CropAnalyzerApp({super.key});

  /// Initializes Firebase before running the app.
  static Future<void> initializeApp() async {
    WidgetsFlutterBinding.ensureInitialized();
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('Firebase initialization error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: '/splash',
      redirect: (context, state) {
        final user = FirebaseAuth.instance.currentUser;
        final location = state.matchedLocation;
        final isAuthRoute = location == '/login' ||
            location == '/signup' ||
            location == '/forgot-password' ||
            location == '/splash';
        if (user == null && !isAuthRoute) return '/login';
        if (user != null &&
            (location == '/login' ||
                location == '/signup' ||
                location == '/splash')) {
          return '/dashboard';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/splash', builder: (context, state) => const PlaceholderScreen(title: 'Splash Screen')),
        GoRoute(path: '/login', builder: (context, state) => const PlaceholderScreen(title: 'Login Screen')),
        GoRoute(path: '/signup', builder: (context, state) => const PlaceholderScreen(title: 'Signup Screen')),
        GoRoute(path: '/forgot-password', builder: (context, state) => const PlaceholderScreen(title: 'Forgot Password')),
        GoRoute(path: '/dashboard', builder: (context, state) => const PlaceholderScreen(title: 'Dashboard')),
        GoRoute(path: '/quadrat', builder: (context, state) => const PlaceholderScreen(title: 'Quadrat Screen')),
        GoRoute(path: '/loading', builder: (context, state) => const PlaceholderScreen(title: 'Loading Screen')),
        GoRoute(
          path: '/result',
          builder: (context, state) {
            final extra = state.extra;
            return PlaceholderScreen(title: 'Result Screen', extra: extra);
          },
        ),
        GoRoute(path: '/comparison', builder: (context, state) => const PlaceholderScreen(title: 'Comparison Screen')),
        GoRoute(path: '/reports', builder: (context, state) => const PlaceholderScreen(title: 'Reports Screen')),
        GoRoute(
          path: '/pdf-preview',
          builder: (context, state) {
            final extra = state.extra;
            return PlaceholderScreen(title: 'PDF Preview', extra: extra);
          },
        ),
        GoRoute(path: '/history', builder: (context, state) => const PlaceholderScreen(title: 'History Screen')),
        GoRoute(path: '/profile', builder: (context, state) => const PlaceholderScreen(title: 'Profile Screen')),
        GoRoute(path: '/settings', builder: (context, state) => const PlaceholderScreen(title: 'Settings Screen')),
        GoRoute(path: '/change-password', builder: (context, state) => const PlaceholderScreen(title: 'Change Password')),
        GoRoute(path: '/chatbot', builder: (context, state) => const PlaceholderScreen(title: 'Chatbot Screen')),
        GoRoute(path: '/weather', builder: (context, state) => const PlaceholderScreen(title: 'Weather Screen')),
        GoRoute(path: '/help', builder: (context, state) => const PlaceholderScreen(title: 'Help Screen')),
      ],
      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(
          child: Text(
            'Page not found: ${state.error}',
            style: const TextStyle(color: Colors.black54),
          ),
        ),
      ),
    );

    return MaterialApp.router(
      title: 'Crop Analyzer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: AppColors.primary,
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 2,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
            borderSide: BorderSide(color: AppColors.primary, width: 1.5),
          ),
          labelStyle: const TextStyle(color: Colors.black54),
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
        colorScheme: ColorScheme.fromSwatch(primarySwatch: AppColors.primarySwatch).copyWith(
          secondary: AppColors.primary,
        ),
      ),
      routerConfig: router,
    );
  }
}

/// Placeholder screen used when a feature screen is missing.
/// Prevents compilation errors for undefined imports.
class PlaceholderScreen extends StatelessWidget {
  final String title;
  final Object? extra;
  const PlaceholderScreen({super.key, required this.title, this.extra});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.construction, size: 80, color: AppColors.primary),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'This screen is under development.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              if (extra != null) ...[
                const SizedBox(height: 16),
                Text(
                  'Extra data: $extra',
                  style: const TextStyle(fontSize: 14, color: Colors.black54),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go('/dashboard'),
                child: const Text('Go to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}