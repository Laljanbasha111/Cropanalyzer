import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'app/theme/app_colors.dart';

// Feature imports
import 'features/authentication/screens/splash_screen.dart';
import 'features/authentication/screens/login_screen.dart';
import 'features/authentication/screens/register_screen.dart';
import 'features/authentication/screens/forgot_password_screen.dart';
import 'features/authentication/screens/change_password_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/analysis/screens/quadrat_screen.dart';
import 'features/analysis/screens/loading_screen.dart';
import 'features/analysis/screens/result_screen.dart';
import 'features/analysis/screens/comparison_screen.dart';
import 'features/reports/screens/reports_screen.dart';
import 'features/reports/screens/pdf_preview_screen.dart';
import 'features/history/screens/history_screen.dart';
import 'features/profile/screens/profile_screen.dart';
import 'features/profile/screens/settings_screen.dart';
import 'features/chatbot/screens/chatbot_screen.dart';
import 'features/weather/screens/weather_screen.dart';
import 'features/help/screens/help_screen.dart';

/// Entry point of the Crop Analyzer app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }
  runApp(const CropAnalyzerApp());
}

/// Root widget of the Crop Analyzer app.
class CropAnalyzerApp extends StatelessWidget {
  const CropAnalyzerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter(
      initialLocation: '/splash',
      redirect: (context, state) {
        final user = FirebaseAuth.instance.currentUser;
        final loggingIn = state.subloc == '/login' ||
            state.subloc == '/register' ||
            state.subloc == '/forgot-password' ||
            state.subloc == '/splash';
        if (user == null && !loggingIn) return '/login';
        if (user != null && (state.subloc == '/login' || state.subloc == '/register')) {
          return '/home';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
        GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
        GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
        GoRoute(path: '/forgot-password', builder: (context, state) => const ForgotPasswordScreen()),
        GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
        GoRoute(path: '/quadrat', builder: (context, state) => const QuadratScreen()),
        GoRoute(path: '/loading', builder: (context, state) => const LoadingScreen()),
        GoRoute(path: '/result', builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return ResultScreen(extra: extra);
        }),
        GoRoute(path: '/comparison', builder: (context, state) => const ComparisonScreen()),
        GoRoute(path: '/reports', builder: (context, state) => const ReportsScreen()),
        GoRoute(path: '/pdf-preview', builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          return PdfPreviewScreen(extra: extra);
        }),
        GoRoute(path: '/history', builder: (context, state) => const HistoryScreen()),
        GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen()),
        GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen()),
        GoRoute(path: '/change-password', builder: (context, state) => const ChangePasswordScreen()),
        GoRoute(path: '/chatbot', builder: (context, state) => const ChatbotScreen()),
        GoRoute(path: '/weather', builder: (context, state) => const WeatherScreen()),
        GoRoute(path: '/help', builder: (context, state) => const HelpScreen()),
      ],
      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Error')),
        body: Center(child: Text('Page not found: ${state.error}')),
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
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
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
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          labelStyle: const TextStyle(color: Colors.black54),
        ),
        cardTheme: CardTheme(
          color: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.green).copyWith(
          secondary: AppColors.primary,
        ),
      ),
      routerConfig: router,
    );
  }
}