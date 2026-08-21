import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/theme_service.dart';

/// A reusable floating heart particle background.
/// Dynamically shifts palette according to active theme.
/// Subtle 20% intensity — atmospheric but not distracting.
class FloatingHeartsBackground extends StatefulWidget {
  final Widget? child;
  final int heartCount;

  const FloatingHeartsBackground({
    super.key,
    this.child,
    this.heartCount = 10,
  });

  @override
  State<FloatingHeartsBackground> createState() => _FloatingHeartsBackgroundState();
}

class _FloatingHeartsBackgroundState extends State<FloatingHeartsBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_HeartParticle> _particles;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    _particles = List.generate(widget.heartCount, (index) => _createParticle());

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  _HeartParticle _createParticle({bool initialRandomY = true}) {
    return _HeartParticle(
      xRatio: _random.nextDouble(),
      yRatio: initialRandomY ? _random.nextDouble() : 1.15,
      size: 15.0 + _random.nextDouble() * 26.0,
      speed: 0.028 + _random.nextDouble() * 0.045,
      opacity: 0.06 + _random.nextDouble() * 0.06, // Subtle: 6%-12%
      swayFrequency: 0.7 + _random.nextDouble() * 1.5,
      swayAmplitude: 0.025 + _random.nextDouble() * 0.04,
      rotation: (_random.nextDouble() - 0.5) * 0.4,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, mode, _) {
        final palette = ThemeService.getPalette(mode);

        return Stack(
          children: [
            // 1. Base gradient background
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      palette.bgPrimary,
                      palette.bgSecondary,
                    ],
                  ),
                ),
              ),
            ),

            // 2. Subtle ambient glow (very faint)
            Positioned.fill(
              child: CustomPaint(
                painter: _AmbientHeartGlowPainter(
                  glowColor: palette.heartParticleColor,
                  isDark: palette.isDark,
                ),
              ),
            ),

            // 3. Floating heart particles (20% intensity)
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _HeartsPainter(
                        particles: _particles,
                        progress: _controller.value,
                        heartColor: palette.heartParticleColor,
                        isDark: palette.isDark,
                      ),
                    );
                  },
                ),
              ),
            ),

            // 4. Foreground UI Content
            if (widget.child != null) Positioned.fill(child: widget.child!),
          ],
        );
      },
    );
  }
}

class _HeartParticle {
  double xRatio;
  double yRatio;
  double size;
  double speed;
  double opacity;
  double swayFrequency;
  double swayAmplitude;
  double rotation;

  _HeartParticle({
    required this.xRatio,
    required this.yRatio,
    required this.size,
    required this.speed,
    required this.opacity,
    required this.swayFrequency,
    required this.swayAmplitude,
    required this.rotation,
  });
}

class _HeartsPainter extends CustomPainter {
  final List<_HeartParticle> particles;
  final double progress;
  final Color heartColor;
  final bool isDark;

  _HeartsPainter({
    required this.particles,
    required this.progress,
    required this.heartColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Path heartPathCache = _createHeartPath();

    for (final p in particles) {
      double currentY = (p.yRatio - (progress * p.speed * 10)) % 1.25;
      if (currentY < -0.1) currentY += 1.35;

      final double sway = math.sin((progress * 2 * math.pi * p.swayFrequency) + p.xRatio * 10) * p.swayAmplitude;
      final double currentX = (p.xRatio + sway).clamp(0.0, 1.0);

      final double px = currentX * size.width;
      final double py = currentY * size.height;

      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(p.rotation);

      final double scale = p.size / 24.0;
      canvas.scale(scale);

      // Light & subtle: visible but not distracting
      final double alpha = isDark
          ? (p.opacity * 1.5).clamp(0.06, 0.18)
          : p.opacity.clamp(0.05, 0.12);

      final paint = Paint()
        ..color = heartColor.withValues(alpha: alpha)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true;

      canvas.drawPath(heartPathCache, paint);
      canvas.restore();
    }
  }

  Path _createHeartPath() {
    final path = Path();
    path.moveTo(0, 6);
    path.cubicTo(-6, -4, -14, 2, -14, 9);
    path.cubicTo(-14, 15, -6, 20, 0, 25);
    path.cubicTo(6, 20, 14, 15, 14, 9);
    path.cubicTo(14, 2, 6, -4, 0, 6);
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _HeartsPainter oldDelegate) => true;
}

class _AmbientHeartGlowPainter extends CustomPainter {
  final Color glowColor;
  final bool isDark;

  _AmbientHeartGlowPainter({required this.glowColor, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    // Very subtle ambient glow — just barely visible
    final glowPaint1 = Paint()
      ..shader = RadialGradient(
        colors: [
          glowColor.withValues(alpha: isDark ? 0.10 : 0.07),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.85, size.height * 0.18),
        radius: size.width * 0.4,
      ));
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.18), size.width * 0.4, glowPaint1);

    final glowPaint2 = Paint()
      ..shader = RadialGradient(
        colors: [
          glowColor.withValues(alpha: isDark ? 0.08 : 0.05),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.15, size.height * 0.65),
        radius: size.width * 0.45,
      ));
    canvas.drawCircle(Offset(size.width * 0.15, size.height * 0.65), size.width * 0.45, glowPaint2);
  }

  @override
  bool shouldRepaint(covariant _AmbientHeartGlowPainter oldDelegate) =>
      oldDelegate.glowColor != glowColor || oldDelegate.isDark != isDark;
}
