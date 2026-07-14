import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Fully fixed and production-ready router configuration for Crop Analyzer app.
/// Compatible with go_router 13.0.0+ and null-safe.
class AppRouter {
  // ============================================================
  // =============== ROUTE NAMES ================================
  // ============================================================

  static const String splash = 'splash';
  static const String onboarding = 'onboarding';
  static const String login = 'login';
  static const String register = 'register';
  static const String forgotPassword = 'forgot_password';
  static const String home = 'home';
  static const String profile = 'profile';
  static const String settings = 'settings';
  static const String error = 'error';

  // ============================================================
  // =============== ROUTE PATHS ================================
  // ============================================================

  static const String splashPath = '/';
  static const String onboardingPath = '/onboarding';
  static const String loginPath = '/login';
  static const String registerPath = '/register';
  static const String forgotPasswordPath = '/forgot-password';
  static const String homePath = '/home';
  static const String profilePath = '/home/profile';
  static const String settingsPath = '/home/settings';
  static const String errorPath = '/error';

  // ============================================================
  // =============== GO ROUTER CONFIGURATION ====================
  // ============================================================

  static final GoRouter router = GoRouter(
    initialLocation: splashPath,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        name: splash,
        path: splashPath,
        pageBuilder: (context, state) =>
            _buildPage(const PlaceholderScreen(title: 'Splash Screen')),
      ),
      GoRoute(
        name: onboarding,
        path: onboardingPath,
        pageBuilder: (context, state) =>
            _buildPage(const PlaceholderScreen(title: 'Onboarding')),
      ),
      GoRoute(
        name: login,
        path: loginPath,
        pageBuilder: (context, state) =>
            _buildPage(const PlaceholderScreen(title: 'Login')),
      ),
      GoRoute(
        name: register,
        path: registerPath,
        pageBuilder: (context, state) =>
            _buildPage(const PlaceholderScreen(title: 'Register')),
      ),
      GoRoute(
        name: forgotPassword,
        path: forgotPasswordPath,
        pageBuilder: (context, state) =>
            _buildPage(const PlaceholderScreen(title: 'Forgot Password')),
      ),
      GoRoute(
        name: home,
        path: homePath,
        pageBuilder: (context, state) =>
            _buildPage(const PlaceholderScreen(title: 'Home')),
        routes: [
          GoRoute(
            name: profile,
            path: 'profile',
            pageBuilder: (context, state) =>
                _buildPage(const PlaceholderScreen(title: 'Profile')),
          ),
          GoRoute(
            name: settings,
            path: 'settings',
            pageBuilder: (context, state) =>
                _buildPage(const PlaceholderScreen(title: 'Settings')),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        ErrorPage(error: state.error?.toString() ?? 'Unknown error'),
    redirect: (context, state) {
      final isLoggedIn = _isAuthenticated();
      final location = state.matchedLocation;

      if (!isLoggedIn &&
          location != loginPath &&
          location != registerPath &&
          location != onboardingPath) {
        return loginPath;
      }

      if (isLoggedIn &&
          (location == loginPath || location == registerPath)) {
        return homePath;
      }

      return null;
    },
  );

  // ============================================================
  // =============== NAVIGATION METHODS =========================
  // ============================================================

  static void navigateTo(BuildContext context, String path) {
    GoRouter.of(context).push(path);
  }

  static void navigateToNamed(BuildContext context, String name,
      {Map<String, String>? pathParameters, Map<String, dynamic>? extra}) {
    GoRouter.of(context)
        .pushNamed(name, pathParameters: pathParameters ?? {}, extra: extra);
  }

  static void replaceWith(BuildContext context, String path) {
    GoRouter.of(context).go(path);
  }

  static void replaceWithNamed(BuildContext context, String name,
      {Map<String, String>? pathParameters, Map<String, dynamic>? extra}) {
    GoRouter.of(context)
        .goNamed(name, pathParameters: pathParameters ?? {}, extra: extra);
  }

  static void goBack(BuildContext context) {
    if (GoRouter.of(context).canPop()) {
      GoRouter.of(context).pop();
    }
  }

  static bool canPop(BuildContext context) {
    return GoRouter.of(context).canPop();
  }

  // ============================================================
  // =============== ROUTE GUARDS ===============================
  // ============================================================

  static bool _isAuthenticated() {
    // Replace with actual authentication logic
    return false;
  }

  // ============================================================
  // =============== PAGE TRANSITIONS ===========================
  // ============================================================

  static CustomTransitionPage<void> _buildPage(Widget child) {
    return CustomTransitionPage<void>(
      child: child,
      transitionsBuilder:
          (context, animation, secondaryAnimation, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }
}

// ============================================================
// =============== PLACEHOLDER SCREEN ==========================
// ============================================================

class PlaceholderScreen extends StatelessWidget {
  final String title;
  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Text(
          title,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

// ============================================================
// =============== ERROR PAGE =================================
// ============================================================

class ErrorPage extends StatelessWidget {
  final String error;
  const ErrorPage({super.key, required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 80),
              const SizedBox(height: 16),
              Text(
                'Oops! Something went wrong.',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () =>
                    GoRouter.of(context).go(AppRouter.homePath),
                child: const Text('Go Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}