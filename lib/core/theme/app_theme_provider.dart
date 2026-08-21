import 'package:flutter/material.dart';
import '../services/theme_service.dart';

class AppThemeProvider extends InheritedWidget {
  final AppThemePalette palette;

  const AppThemeProvider({
    super.key,
    required this.palette,
    required super.child,
  });

  static AppThemePalette of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<AppThemeProvider>();
    if (provider == null) {
      // Fallback in case it's called outside of the provider (e.g. during some initializations)
      return ThemeService().palette;
    }
    return provider.palette;
  }

  @override
  bool updateShouldNotify(AppThemeProvider oldWidget) {
    return palette.mode != oldWidget.palette.mode;
  }
}
