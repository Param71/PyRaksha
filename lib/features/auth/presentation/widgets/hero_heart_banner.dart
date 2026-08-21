import 'dart:math' as math;
import 'package:flutter/material.dart';

class HeroHeartBanner extends StatefulWidget {
  final double height;
  const HeroHeartBanner({super.key, required this.height});

  @override
  State<HeroHeartBanner> createState() => _HeroHeartBannerState();
}

class _HeroHeartBannerState extends State<HeroHeartBanner> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: widget.height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFB5C6), // Intense radiant candy sky pink
            Color(0xFFFFA5BA),
            Color(0xFFFF95AC),
          ],
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // 1. Top-Left Floating Cloud
          Positioned(
            top: widget.height * 0.16,
            left: 26,
            child: _buildSmallCloud(width: 56, height: 18, puffSize: 24, puffOffset: 14),
          ),

          // 2. Top-Right Floating Cloud
          Positioned(
            top: widget.height * 0.20,
            right: 26,
            child: _buildSmallCloud(width: 62, height: 20, puffSize: 26, puffOffset: 26),
          ),

          // 3. Middle Floating Cloud (Far Left background)
          Positioned(
            top: widget.height * 0.38,
            left: 10,
            child: _buildSmallCloud(width: 48, height: 15, puffSize: 20, puffOffset: 12),
          ),

          // 4. Middle Floating Cloud (Far Right background)
          Positioned(
            top: widget.height * 0.42,
            right: 12,
            child: _buildSmallCloud(width: 52, height: 16, puffSize: 22, puffOffset: 18),
          ),

          // 5. Back Cloud Bank (Behind Heart)
          Positioned(
            bottom: 30,
            left: -15,
            right: -15,
            height: 105,
            child: CustomPaint(
              painter: CloudBankPainter(
                cloudColor: const Color(0xFFFFF0F5).withValues(alpha: 0.95),
                puffs: const [
                  _Puff(0.06, 42),
                  _Puff(0.22, 50),
                  _Puff(0.40, 58),
                  _Puff(0.58, 54),
                  _Puff(0.76, 48),
                  _Puff(0.94, 40),
                ],
              ),
            ),
          ),

          // 6. Central 3D Plump Round Pink Heart with gentle float animation
          Positioned(
            top: widget.height * 0.10,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final double floatOffset = math.sin(_controller.value * math.pi) * 6;
                return Transform.translate(
                  offset: Offset(0, -floatOffset),
                  child: child,
                );
              },
              child: SizedBox(
                width: 195,
                height: 175,
                child: CustomPaint(
                  painter: Plump3DRoundHeartPainter(),
                ),
              ),
            ),
          ),

          // 7. Foreground Cloud Bank (In front of Heart base, billowing cloud domes)
          Positioned(
            bottom: -8,
            left: -20,
            right: -20,
            height: 95,
            child: CustomPaint(
              painter: CloudBankPainter(
                cloudColor: Colors.white,
                puffs: const [
                  _Puff(0.04, 38),
                  _Puff(0.16, 46),
                  _Puff(0.33, 52),
                  _Puff(0.50, 56),
                  _Puff(0.67, 50),
                  _Puff(0.83, 44),
                  _Puff(0.96, 36),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallCloud({
    required double width,
    required double height,
    required double puffSize,
    required double puffOffset,
  }) {
    return SizedBox(
      width: width,
      height: height + (puffSize / 2),
      child: Stack(
        alignment: Alignment.bottomLeft,
        children: [
          // Base pill
          Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(height / 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF6F91).withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
          // Top circular puff
          Positioned(
            left: puffOffset,
            bottom: height * 0.35,
            child: Container(
              width: puffSize,
              height: puffSize,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF6F91).withValues(alpha: 0.15),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- DATA CLASS FOR CLOUD PUFFS ---
class _Puff {
  final double xRatio; // 0.0 to 1.0
  final double radius;
  const _Puff(this.xRatio, this.radius);
}

// --- CLOUD BANK PAINTER ---
class CloudBankPainter extends CustomPainter {
  final Color cloudColor;
  final List<_Puff> puffs;

  CloudBankPainter({required this.cloudColor, required this.puffs});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = cloudColor
      ..style = PaintingStyle.fill;

    // Draw intense shadow underneath cloud bank
    final shadowPaint = Paint()
      ..color = const Color(0xFFE84474).withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);

    for (var puff in puffs) {
      final center = Offset(size.width * puff.xRatio, size.height - puff.radius * 0.7);
      canvas.drawCircle(center + const Offset(0, 6), puff.radius, shadowPaint);
    }

    // Draw solid cloud puffs
    for (var puff in puffs) {
      final center = Offset(size.width * puff.xRatio, size.height - puff.radius * 0.7);
      canvas.drawCircle(center, puff.radius, paint);
    }

    // Fill bottom baseline
    final rect = Rect.fromLTWH(0, size.height * 0.5, size.width, size.height * 0.5 + 30);
    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant CloudBankPainter oldDelegate) => false;
}

// --- 3D PLUMP ROUND HEART PAINTER (ROUND BLUNT BOTTOM & INTENSE COLORS) ---
class Plump3DRoundHeartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Ultra-round, plump, blunt-bottom heart path (Zero sharp corners)
    final path = Path();
    
    // Start at right side of the rounded blunt bottom arc
    path.moveTo(w * 0.55, h * 0.91);

    // Smooth rounded bottom arc (Blunt bowl curve)
    path.quadraticBezierTo(w * 0.50, h * 0.94, w * 0.45, h * 0.91);

    // Left lower flank - gentle convex curve
    path.cubicTo(
      w * 0.26, h * 0.78,
      w * 0.02, h * 0.56,
      w * 0.02, h * 0.32,
    );

    // Top-left round lobe - big circular arc
    path.cubicTo(
      w * 0.02, h * 0.04,
      w * 0.25, 0.0,
      w * 0.50, h * 0.20,
    );

    // Top-right round lobe - big circular arc
    path.cubicTo(
      w * 0.75, 0.0,
      w * 0.98, h * 0.04,
      w * 0.98, h * 0.32,
    );

    // Right lower flank - gentle convex curve
    path.cubicTo(
      w * 0.98, h * 0.56,
      w * 0.74, h * 0.78,
      w * 0.55, h * 0.91,
    );
    path.close();

    // 1. Intense Deep 3D Ambient Drop Shadow under heart
    final shadowPaint = Paint()
      ..color = const Color(0xFFBA093B).withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28);
    canvas.save();
    canvas.translate(0, 16);
    canvas.drawPath(path, shadowPaint);
    canvas.restore();

    // 2. Intense Radiant 3D Strawberry-Magenta Gradient
    final baseGradient = const RadialGradient(
      center: Alignment(-0.25, -0.32),
      radius: 0.95,
      colors: [
        Color(0xFFFF5282), // Intense vivid highlight pink
        Color(0xFFFF2A6D), // Core radiant neon rose
        Color(0xFFE61250), // Deep strawberry magenta
        Color(0xFFB50838), // Rich shadowed ambient base
      ],
      stops: [0.0, 0.35, 0.72, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, w, h));

    final basePaint = Paint()
      ..shader = baseGradient
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, basePaint);

    // 3. Top Specular Sheen (Claymorphic soft matte sheen on top left lobe)
    final highlightPath = Path();
    highlightPath.addOval(
      Rect.fromCenter(
        center: Offset(w * 0.34, h * 0.30),
        width: w * 0.46,
        height: h * 0.38,
      ),
    );

    final highlightPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.75,
        colors: [
          Colors.white.withValues(alpha: 0.48),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(w * 0.1, h * 0.08, w * 0.5, h * 0.5))
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.clipPath(path);
    canvas.drawPath(highlightPath, highlightPaint);

    // 4. Secondary Subtle Top-Right Specular Glow
    final rightHighlightPath = Path();
    rightHighlightPath.addOval(
      Rect.fromCenter(
        center: Offset(w * 0.68, h * 0.32),
        width: w * 0.36,
        height: h * 0.30,
      ),
    );
    final rightHighlightPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.65,
        colors: [
          Colors.white.withValues(alpha: 0.30),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(w * 0.5, h * 0.12, w * 0.4, h * 0.4))
      ..style = PaintingStyle.fill;

    canvas.drawPath(rightHighlightPath, rightHighlightPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
