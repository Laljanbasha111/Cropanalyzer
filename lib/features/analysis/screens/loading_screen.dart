import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';

/// Loading Screen for Crop Analyzer app.
/// Simulates AI-based crop analysis with animated progress and rotating messages.
/// After completion, navigates automatically to the result screen.
class LoadingScreen extends StatefulWidget {
  final Map<String, dynamic>? extra;

  const LoadingScreen({super.key, this.extra});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with SingleTickerProviderStateMixin {
  late String? _imagePath;
  late Map<String, dynamic>? _quadrat;
  late AnimationController _progressController;
  late Animation<double> _progressAnimation;
  Timer? _messageTimer;
  Timer? _navigationTimer;
  int _messageIndex = 0;
  double _progress = 0.0;

  final List<String> _messages = [
    'Processing image...',
    'Detecting crop health...',
    'Analyzing patterns...',
    'Generating report...',
    'Almost done...',
  ];

  @override
  void initState() {
    super.initState();
    _imagePath = widget.extra?['imagePath'] as String?;
    _quadrat = widget.extra?['quadrat'] as Map<String, dynamic>?;

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );

    _progressAnimation =
    Tween<double>(begin: 0, end: 1).animate(_progressController)
      ..addListener(() {
        setState(() {
          _progress = _progressAnimation.value;
        });
      });

    _progressController.forward();
    _startMessageRotation();
    _startNavigationTimer();
  }

  /// Rotates loading messages every 2 seconds.
  void _startMessageRotation() {
    _messageTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      setState(() {
        _messageIndex = (_messageIndex + 1) % _messages.length;
      });
    });
  }

  /// Simulates analysis completion and navigates to result screen.
  void _startNavigationTimer() {
    _navigationTimer = Timer(const Duration(seconds: 7), () {
      if (mounted) {
        context.go('/result', extra: {
          'imagePath': _imagePath,
          'quadrat': _quadrat,
          'analysis': {
            'health': 'Healthy',
            'confidence': 0.92,
            'summary':
            'The analyzed crop area shows strong vegetation health with minimal stress indicators.',
          },
        });
      }
    });
  }

  @override
  void dispose() {
    _progressController.dispose();
    _messageTimer?.cancel();
    _navigationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int percentage = (_progress * 100).clamp(0, 100).toInt();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.agriculture,
                  size: 100,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 40),
                const Text(
                  'Analyzing Crop...',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 30),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 140,
                      height: 140,
                      child: CircularProgressIndicator(
                        value: _progress,
                        strokeWidth: 8,
                        color: AppColors.primary,
                        backgroundColor: Colors.grey.shade200,
                      ),
                    ),
                    Text(
                      '$percentage%',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: child,
                  ),
                  child: Text(
                    _messages[_messageIndex],
                    key: ValueKey<String>(_messages[_messageIndex]),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                      height: 1.4,
                    ),
                  ),
                ),
                const SizedBox(height: 60),
                const Text(
                  'Please wait while we analyze your crop image...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.black45,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}