import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Clean native vector logo widget used across in-app screens.
/// Renders high-fidelity vector graphics (SVG/CustomPainter) with theme adaptation.
class PyRakshaLogo extends StatelessWidget {
  final double size;
  final Color? color;
  final bool useGradient;
  final LinearGradient? gradient;

  const PyRakshaLogo({
    super.key,
    this.size = 36.0,
    this.color,
    this.useGradient = false,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.primary;

    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.asset(
        'assets/logos/logo.svg',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(effectiveColor, BlendMode.srcIn),
        fit: BoxFit.contain,
        placeholderBuilder: (context) => CustomPaint(
          size: Size(size, size),
          painter: _PyRakshaVectorPainter(color: effectiveColor),
        ),
      ),
    );
  }
}

/// Fallback custom vector painter for Heart + Shield + Upward Arrow symbol
class _PyRakshaVectorPainter extends CustomPainter {
  final Color color;

  _PyRakshaVectorPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final scaleX = size.width / 100.0;
    final scaleY = size.height / 100.0;

    // Heart / Shield outer path
    final path = Path();
    path.moveTo(25 * scaleX, 45 * scaleY);
    path.cubicTo(25 * scaleX, 30 * scaleY, 45 * scaleX, 25 * scaleY, 50 * scaleX, 40 * scaleY);
    path.cubicTo(55 * scaleX, 25 * scaleY, 75 * scaleX, 30 * scaleY, 75 * scaleX, 45 * scaleY);
    path.cubicTo(75 * scaleX, 65 * scaleY, 50 * scaleX, 80 * scaleY, 50 * scaleX, 80 * scaleY);
    path.cubicTo(50 * scaleX, 80 * scaleY, 25 * scaleX, 65 * scaleY, 25 * scaleX, 45 * scaleY);
    path.close();

    // Internal upward arrow
    path.moveTo(50 * scaleX, 40 * scaleY);
    path.lineTo(50 * scaleX, 80 * scaleY);
    path.moveTo(35 * scaleX, 65 * scaleY);
    path.lineTo(50 * scaleX, 50 * scaleY);
    path.lineTo(65 * scaleX, 65 * scaleY);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PyRakshaVectorPainter oldDelegate) =>
      oldDelegate.color != color;
}
