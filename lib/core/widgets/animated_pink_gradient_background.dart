import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/theme_service.dart';

/// A soothing, dynamic animated background with breathing gradient and floating ambient blooms.
/// Seamlessly shifts palette between Blush Rose, Warm Clay, and Obsidian Dark.
class AnimatedPinkGradientBackground extends StatefulWidget {
  final Widget? child;
  final BorderRadius? borderRadius;

  const AnimatedPinkGradientBackground({
    super.key,
    this.child,
    this.borderRadius,
  });

  @override
  State<AnimatedPinkGradientBackground> createState() => _AnimatedPinkGradientBackgroundState();
}

class _AnimatedPinkGradientBackgroundState extends State<AnimatedPinkGradientBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final border = widget.borderRadius ?? BorderRadius.zero;

    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, mode, _) {
        final palette = ThemeService.getPalette(mode);

        return ClipRRect(
          borderRadius: border,
          child: Stack(
            children: [
              // 1. Animated Breathing Gradient (Isolated in GPU layer for 120 FPS smoothness)
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final progress = _controller.value;
                      final double beginX = -0.8 + 0.4 * math.sin(progress * math.pi * 2);
                      final double beginY = -1.0 + 0.3 * math.cos(progress * math.pi * 2);
                      final double endX = 0.8 + 0.4 * math.cos(progress * math.pi * 2);
                      final double endY = 1.0 + 0.3 * math.sin(progress * math.pi * 2);

                      return Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(beginX, beginY),
                            end: Alignment(endX, endY),
                            colors: palette.bgGradientColors,
                            stops: const [0.0, 0.35, 0.70, 1.0],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // 2. Animated Ambient Glowing Blooms (Isolated GPU layer)
              Positioned.fill(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _AmbientBloomsPainter(
                          progress: _controller.value,
                          accentColor1: palette.primaryAccent,
                          accentColor2: palette.secondaryAccent,
                          isDark: palette.isDark,
                        ),
                      );
                    },
                  ),
                ),
              ),

              // 3. Foreground Child Widget
              if (widget.child != null) Positioned.fill(child: widget.child!),
            ],
          ),
        );
      },
    );
  }
}

class _AmbientBloomsPainter extends CustomPainter {
  final double progress;
  final Color accentColor1;
  final Color accentColor2;
  final bool isDark;

  _AmbientBloomsPainter({
    required this.progress,
    required this.accentColor1,
    required this.accentColor2,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress * math.pi * 2;
    final double alphaScale = isDark ? 1.4 : 1.0;

    // Bloom 1 (Top-Left Accent Glow)
    final double b1X = size.width * (0.25 + 0.10 * math.sin(t));
    final double b1Y = size.height * (0.20 + 0.08 * math.cos(t));
    final double b1Radius = size.width * 0.45;
    final paint1 = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor1.withValues(alpha: (0.12 * alphaScale).clamp(0.0, 0.3)),
          accentColor1.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: Offset(b1X, b1Y), radius: b1Radius));
    canvas.drawCircle(Offset(b1X, b1Y), b1Radius, paint1);

    // Bloom 2 (Bottom-Right Secondary Glow)
    final double b2X = size.width * (0.75 + 0.12 * math.cos(t));
    final double b2Y = size.height * (0.70 + 0.10 * math.sin(t));
    final double b2Radius = size.width * 0.50;
    final paint2 = Paint()
      ..shader = RadialGradient(
        colors: [
          accentColor2.withValues(alpha: (0.09 * alphaScale).clamp(0.0, 0.25)),
          accentColor2.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: Offset(b2X, b2Y), radius: b2Radius));
    canvas.drawCircle(Offset(b2X, b2Y), b2Radius, paint2);
  }

  @override
  bool shouldRepaint(covariant _AmbientBloomsPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.accentColor1 != accentColor1;
}
