import 'package:flutter/material.dart';

/// A custom, ultra-smooth and intentional page route transition
/// combining subtle scale, slide, and fade with an easeOutCubic curve.
class SmoothPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SmoothPageRoute({
    required this.page,
    super.settings,
  }) : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: const Duration(milliseconds: 380),
          reverseTransitionDuration: const Duration(milliseconds: 320),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curvedAnimation = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );

            // Subtle slide up from bottom-slight offset
            final slideTween = Tween<Offset>(
              begin: const Offset(0.0, 0.08),
              end: Offset.zero,
            ).animate(curvedAnimation);

            // Subtle scale up from 0.96 to 1.0
            final scaleTween = Tween<double>(
              begin: 0.96,
              end: 1.0,
            ).animate(curvedAnimation);

            // Fade in from 0.0 to 1.0
            final fadeTween = Tween<double>(
              begin: 0.0,
              end: 1.0,
            ).animate(curvedAnimation);

            // Secondary animation for the page underneath (scale down slightly)
            final secondaryCurved = CurvedAnimation(
              parent: secondaryAnimation,
              curve: Curves.easeOutCubic,
            );
            final underScaleTween = Tween<double>(
              begin: 1.0,
              end: 0.96,
            ).animate(secondaryCurved);

            return SlideTransition(
              position: slideTween,
              child: ScaleTransition(
                scale: scaleTween,
                child: FadeTransition(
                  opacity: fadeTween,
                  child: ScaleTransition(
                    scale: underScaleTween,
                    child: child,
                  ),
                ),
              ),
            );
          },
        );
}
