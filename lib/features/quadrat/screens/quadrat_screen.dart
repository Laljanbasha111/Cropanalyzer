import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';

/// Quadrat Screen for Crop Analyzer app.
/// Displays the selected image and allows the user to draw and adjust
/// a rectangular quadrat area for analysis.
/// Supports dragging, resizing, and resetting the quadrat.
class QuadratScreen extends StatefulWidget {
  final Map<String, dynamic>? extra;

  const QuadratScreen({super.key, this.extra});

  @override
  State<QuadratScreen> createState() => _QuadratScreenState();
}

class _QuadratScreenState extends State<QuadratScreen> {
  late String? _imagePath;
  Rect? _quadratRect;
  bool _isDragging = false;
  Offset? _dragStart;
  Rect? _initialRect;
  final double _handleRadius = 12.0;

  @override
  void initState() {
    super.initState();
    _imagePath = widget.extra?['imagePath'] as String?;
  }

  /// Resets quadrat to default centered position.
  void _resetQuadrat(Size size) {
    setState(() {
      final double marginX = size.width * 0.2;
      final double marginY = size.height * 0.2;
      _quadratRect = Rect.fromLTWH(
        marginX,
        marginY,
        size.width - 2 * marginX,
        size.height - 2 * marginY,
      );
    });
  }

  /// Handles drag start for moving or resizing quadrat.
  void _onPanStart(DragStartDetails details, Size size) {
    if (_quadratRect == null) return;
    final Offset pos = details.localPosition;
    _dragStart = pos;
    _initialRect = _quadratRect;
    _isDragging = true;
  }

  /// Handles drag update for moving quadrat.
  void _onPanUpdate(DragUpdateDetails details, Size size) {
    if (!_isDragging || _quadratRect == null || _initialRect == null) return;
    final Offset delta = details.localPosition - _dragStart!;
    setState(() {
      _quadratRect = _initialRect!.shift(delta);
    });
  }

  /// Handles drag end.
  void _onPanEnd(DragEndDetails details) {
    _isDragging = false;
  }

  /// Handles resizing when dragging corner handles.
  void _onHandleDrag(Offset localPosition, Size size, String corner) {
    if (_quadratRect == null) return;
    Rect rect = _quadratRect!;
    switch (corner) {
      case 'tl':
        rect = Rect.fromPoints(localPosition, rect.bottomRight);
        break;
      case 'tr':
        rect = Rect.fromPoints(
            Offset(rect.left, localPosition.dy), Offset(localPosition.dx, rect.bottom));
        break;
      case 'bl':
        rect = Rect.fromPoints(
            Offset(localPosition.dx, rect.top), Offset(rect.right, localPosition.dy));
        break;
      case 'br':
        rect = Rect.fromPoints(rect.topLeft, localPosition);
        break;
    }
    setState(() {
      _quadratRect = rect;
    });
  }

  /// Navigates to analysis screen with quadrat data.
  void _analyzeImage() {
    if (_imagePath == null || _quadratRect == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a valid area before analyzing.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    context.go('/analysis', extra: {
      'imagePath': _imagePath,
      'quadrat': {
        'left': _quadratRect!.left,
        'top': _quadratRect!.top,
        'right': _quadratRect!.right,
        'bottom': _quadratRect!.bottom,
      },
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_imagePath == null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: const Text('Select Analysis Area'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(
          child: Text(
            'No image found.\nPlease go back and select an image.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text('Select Analysis Area'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final Size size = Size(constraints.maxWidth, constraints.maxHeight);
          _quadratRect ??= Rect.fromLTWH(
            size.width * 0.2,
            size.height * 0.2,
            size.width * 0.6,
            size.height * 0.6,
          );

          return Stack(
            children: [
              Positioned.fill(
                child: Image.file(
                  File(_imagePath!),
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: GestureDetector(
                  onPanStart: (details) => _onPanStart(details, size),
                  onPanUpdate: (details) => _onPanUpdate(details, size),
                  onPanEnd: _onPanEnd,
                  child: CustomPaint(
                    painter: QuadratPainter(
                      rect: _quadratRect!,
                      handleRadius: _handleRadius,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 16,
                left: 0,
                right: 0,
                child: const Center(
                  child: Text(
                    'Drag corners to adjust the analysis area',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 4,
                          offset: Offset(1, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              // Corner handles
              ..._buildHandles(size),
              Positioned(
                bottom: 20,
                left: 20,
                right: 20,
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.primary, width: 2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: () => _resetQuadrat(size),
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _analyzeImage,
                        child: const Text(
                          'Analyze',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Builds draggable corner handles for resizing quadrat.
  List<Widget> _buildHandles(Size size) {
    if (_quadratRect == null) return [];
    final rect = _quadratRect!;
    return [
      _buildHandle(rect.topLeft, 'tl', size),
      _buildHandle(rect.topRight, 'tr', size),
      _buildHandle(rect.bottomLeft, 'bl', size),
      _buildHandle(rect.bottomRight, 'br', size),
    ];
  }

  Widget _buildHandle(Offset position, String corner, Size size) {
    return Positioned(
      left: position.dx - _handleRadius,
      top: position.dy - _handleRadius,
      child: GestureDetector(
        onPanUpdate: (details) {
          _onHandleDrag(details.localPosition + position, size, corner);
        },
        child: Container(
          width: _handleRadius * 2,
          height: _handleRadius * 2,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.primary, width: 2),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// Custom painter for drawing quadrat rectangle and overlay.
class QuadratPainter extends CustomPainter {
  final Rect rect;
  final double handleRadius;

  QuadratPainter({required this.rect, required this.handleRadius});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint overlayPaint = Paint()
      ..color = Colors.black.withOpacity(0.4)
      ..style = PaintingStyle.fill;

    final Path overlayPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final Path rectPath = Path()..addRect(rect);
    final Path finalPath = Path.combine(PathOperation.difference, overlayPath, rectPath);
    canvas.drawPath(finalPath, overlayPaint);

    final Paint borderPaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    canvas.drawRect(rect, borderPaint);
  }

  @override
  bool shouldRepaint(covariant QuadratPainter oldDelegate) {
    return oldDelegate.rect != rect;
  }
}