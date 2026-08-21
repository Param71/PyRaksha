import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'core/theme/app_theme_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/transitions/smooth_page_route.dart';
import 'core/services/auth_service.dart';
import 'core/services/loved_ones_service.dart';
import 'core/services/black_box_service.dart';
import 'core/services/calibration_settings_service.dart';
import 'core/services/whisper_network_service.dart';
import 'core/services/theme_service.dart';
import 'core/services/biometric_lock_service.dart';
import 'core/services/language_service.dart';
import 'core/services/notification_service.dart';
import 'core/widgets/biometric_lock_screen.dart';
import 'features/auth/presentation/screens/auth_screen.dart';
import 'features/emergency/presentation/screens/sos_dashboard_screen.dart';
import 'features/emergency/presentation/screens/safe_map_screen.dart';
import 'features/discreet_safety/presentation/screens/stealth_calculator_screen.dart';
import 'features/guardian/presentation/screens/guardian_dashboard_screen.dart';
import 'core/services/supabase_service.dart';
import 'core/services/background_tracking_service.dart';
import 'core/widgets/phone_layout_wrapper.dart';
import 'core/widgets/splash_screen.dart';
import 'core/widgets/not_found_screen.dart';

import 'package:flutter/foundation.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PyRakshaApp());
}
  


class PyRakshaApp extends StatelessWidget {
  const PyRakshaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        final palette = ThemeService.getPalette(themeMode);
        return AppThemeProvider(
          palette: palette,
          child: ValueListenableBuilder<AppFontSize>(
            valueListenable: ThemeService().fontSizeNotifier,
            builder: (context, fontSize, _) {
              final scale = ThemeService().fontScaleFactor;
              return MaterialApp(
                title: 'PyRaksha Women Safety',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme(context),
                onUnknownRoute: (settings) {
                  return SmoothPageRoute(page: const NotFoundScreen());
                },
                builder: (context, child) {
                  return PhoneLayoutWrapper(
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(scale),
                      ),
                      child: child ?? const SizedBox.shrink(),
                    ),
                  );
                },
                home: const AppInitializer(),
              );
            },
          ),
        );
      },
    );
  }
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initServices();
  }

  Future<void> _initServices() async {
    try {
      await SupabaseService.initialize();
    } catch (e) {
      debugPrint('Supabase init note: $e');
    }

    try {
      await AuthService().init();
      await LovedOnesService().init();
      await BlackBoxService().init();
      await CalibrationSettingsService().init();
      await WhisperNetworkService().init();
      await BiometricLockService().init();
      await ThemeService().init();
      await LanguageService().init();
      await NotificationService().init();
    } catch (e) {
      debugPrint('Service init error: $e');
    }

    if (!kIsWeb) {
      try {
        await BackgroundTrackingService.initializeService();
      } catch (e) {
        debugPrint('Background service note: $e');
      }
    }

    // Minimum splash duration for branding and perceived performance
    await Future.delayed(const Duration(milliseconds: 1500));

    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const SplashScreen();
    }
    return const MainNavigationShell();
  }
}

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> with WidgetsBindingObserver {
  bool _isStealthMode = false;
  Timer? _webLocationTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    if (kIsWeb) {
      _startWebLocationFallback();
    }
  }

  void _startWebLocationFallback() {
    _webLocationTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      try {
        final client = SupabaseService.client;
        if (client == null) return;
        final user = client.auth.currentUser;
        if (user == null) return;

        final profile = await client.from('profiles').select('is_location_sharing_enabled, account_role').eq('id', user.id).maybeSingle();
        if (profile != null && profile['is_location_sharing_enabled'] == true && profile['account_role'] != 'guardian') {
          final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.best,
            timeLimit: const Duration(seconds: 5),
          );
          await client.from('profiles').update({
            'last_latitude': position.latitude,
            'last_longitude': position.longitude,
            'last_location_update': DateTime.now().toIso8601String(),
          }).eq('id', user.id);
        }
      } catch (e) {
        debugPrint('Web location sync error: $e');
      }
    });
  }

  @override
  void dispose() {
    _webLocationTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      // Automatically arm biometric shield when leaving or locking device
      BiometricLockService().lockApp();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AuthService().isAuthenticated,
      builder: (context, isAuthenticated, _) {
        if (!isAuthenticated) {
          return const AuthScreen(key: ValueKey('AuthScreen'));
        }

        return ValueListenableBuilder<bool>(
          valueListenable: BiometricLockService().isLockedNotifier,
          builder: (context, isLocked, _) {
            // Role-based routing
            final userRole = AuthService().currentUser.value?.accountRole ?? 'user';
            
            return AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              reverseDuration: const Duration(milliseconds: 350),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.96, end: 1.0).animate(animation),
                    child: child,
                  ),
                );
              },
              child: isLocked
                  ? const BiometricLockScreen(key: ValueKey('BiometricLockScreen'))
                  : userRole == 'guardian'
                      ? const GuardianDashboardScreen(key: ValueKey('GuardianDashboardScreen'))
                      : _isStealthMode
                          ? StealthCalculatorScreen(
                              key: const ValueKey('StealthScreen'),
                              onUnlockSafety: () {
                                setState(() => _isStealthMode = false);
                              },
                            )
                          : SOSDashboardScreen(
                              key: const ValueKey('SOSDashboardScreen'),
                              onOpenStealthMode: () {
                                setState(() => _isStealthMode = true);
                              },
                              onOpenHavens: () {
                                Navigator.push(
                                  context,
                                  SmoothPageRoute(page: const SafeMapScreen()),
                                );
                              },
                            ),
            );
          },
        );
      },
    );
  }
}
