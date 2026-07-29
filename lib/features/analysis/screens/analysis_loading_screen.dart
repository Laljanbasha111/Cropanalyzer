import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../../../app/theme/app_colors.dart';

class AnalysisLoadingScreen extends StatefulWidget {
  final String imagePath;

  const AnalysisLoadingScreen({
    super.key,
    required this.imagePath,
  });

  @override
  State<AnalysisLoadingScreen> createState() =>
      _AnalysisLoadingScreenState();
}

class _AnalysisLoadingScreenState
    extends State<AnalysisLoadingScreen> {
  double _progress = 0.0;

  String _status = "Uploading image...";

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startAnalysis();
  }

  void _startAnalysis() {
    const totalSeconds = 5;

    int elapsed = 0;

    _timer = Timer.periodic(
      const Duration(seconds: 1),
          (timer) {
        elapsed++;

        if (!mounted) return;

        setState(() {
          _progress = elapsed / totalSeconds;

          switch (elapsed) {
            case 1:
              _status = "Uploading image...";
              break;

            case 2:
              _status = "Analyzing crop...";
              break;

            case 3:
              _status = "Detecting disease...";
              break;

            case 4:
              _status = "Generating report...";
              break;

            case 5:
              _status = "Analysis Completed";
              break;
          }
        });

        if (elapsed >= totalSeconds) {
          timer.cancel();

          Future.delayed(
            const Duration(milliseconds: 700),
                () {
              if (!mounted) return;

              context.go(
                "/result",
                extra: {
                  "imagePath": widget.imagePath,
                },
              );
            },
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _buildProgressText() {
    return Text(
      "${(_progress * 100).toInt()}%",
      style: const TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.bold,
        color: AppColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                Lottie.asset(
                  "assets/lottie/ai_processing.json",
                  width: 220,
                  height: 220,
                  repeat: true,
                ),

                const SizedBox(height: 35),

                const Text(
                  "AI Crop Analysis",
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  _status,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.black54,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 35),

                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 10,
                    color: AppColors.primary,
                    backgroundColor: Colors.grey.shade300,
                  ),
                ),

                const SizedBox(height: 20),

                _buildProgressText(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}