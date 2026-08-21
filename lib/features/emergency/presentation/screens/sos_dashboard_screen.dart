import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_android/geolocator_android.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../../../guardian/presentation/screens/guardian_requests_screen.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/pyraksha_logo.dart';
import '../../../../core/models/loved_one_contact.dart';
import '../../../../core/services/emergency_dispatch_service.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/models/user_profile.dart';
import '../../../../core/widgets/floating_hearts_background.dart';
import '../../../../core/widgets/safety_features_sheet.dart';
import '../../../../core/transitions/smooth_page_route.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../user_settings/presentation/screens/profile_screen.dart';
import '../../../discreet_safety/presentation/screens/fake_call_screen.dart';
import '../../../discreet_safety/presentation/screens/control_room_screen.dart';
import '../../../emergency/presentation/screens/loved_ones_screen.dart';
import '../../../transit_vault/presentation/screens/black_box_vault_screen.dart';
import '../../../community_legal/presentation/screens/whisper_network_screen.dart';
import '../../../transit_vault/presentation/screens/transit_log_screen.dart';
import '../../../community_legal/presentation/screens/rights_resources_screen.dart';
import '../../../community_legal/presentation/screens/bureaucracy_flowchart_screen.dart';
import '../../../discreet_safety/presentation/screens/digital_shield_screen.dart';
import '../../../emergency/presentation/screens/sanctuary_directory_screen.dart';
import '../../../user_settings/presentation/screens/settings_screen.dart';
import '../../../../core/services/theme_service.dart';
import '../../../../core/services/language_service.dart';
import '../../../../core/services/permission_guard_service.dart';
import '../../../../core/widgets/live_location_map_modal.dart';
import '../../../../core/services/supabase_service.dart';
import 'safe_map_screen.dart';

class MapCoordinate {
  final double lat;
  final double lon;
  const MapCoordinate(this.lat, this.lon);
}

class SOSDashboardScreen extends StatefulWidget {
  final VoidCallback onOpenStealthMode;
  final VoidCallback onOpenHavens;

  const SOSDashboardScreen({
    super.key,
    required this.onOpenStealthMode,
    required this.onOpenHavens,
  });

  @override
  State<SOSDashboardScreen> createState() => _SOSDashboardScreenState();
}

class _SOSDashboardScreenState extends State<SOSDashboardScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // 1. Live Clock & Animated Greeting
  final ValueNotifier<DateTime> _currentTimeNotifier = ValueNotifier<DateTime>(DateTime.now());
  Timer? _clockTimer;
  final List<String> _greetings = ['Hey hiii', 'Hey heyyy', 'Hey Welcome'];
  int _currentGreetingIndex = 0;
  String get _userName => AuthService().profile?.name.split(' ').first ?? 'there';

  // 2. Realtime GPS Location & Stream
  String _locationPrimary = 'Locating...';
  String _locationNear = '';
  double _currentLat = 0;
  double _currentLng = 0;
  bool _isSyncingLocation = false;
  StreamSubscription<Position>? _positionStreamSub;
  
  // FlutterMap controller
  final MapController _mapController = MapController();

  // 3. Live Device Compass / Heading (North, East, South, West)
  StreamSubscription<MagnetometerEvent>? _magnetometerSub;
  double _compassHeadingDegrees = 45.0; // Default orientation
  String _cardinalDirection = 'NE';

  // Radar Pulse Animation
  late AnimationController _pulseController;

  // Homely Status Toggles
  bool _isSharingWhereabouts = true;

  // 4. Shake Hardware Defense State & 20s Safeguard
  bool _isShakeEnabled = true;
  StreamSubscription<UserAccelerometerEvent>? _accelerometerSub;
  int _shakeCount = 0;
  DateTime _lastShakeTime = DateTime.now();

  // 5. Stealth 2-Second Hold Progress
  double _stealthHoldProgress = 0.0;
  Timer? _stealthHoldTimer;
  Timer? _stealthProgressTimer;

  // 6. Specific SOS 15s Countdown
  List<LovedOneContact> _contacts = [];
  int _specificSosRemaining = 15;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    WidgetsBinding.instance.addObserver(this);
    _startLiveClock();
    _startCompassListener();
    _currentGreetingIndex = math.Random().nextInt(_greetings.length);
    _loadLocation();
    _startRealtimeLocationTracking();
    _loadContacts();
    _startShakeListener();
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _pulseController.dispose();
    _positionStreamSub?.cancel();
    _magnetometerSub?.cancel();
    _accelerometerSub?.cancel();
    _stealthHoldTimer?.cancel();
    _stealthProgressTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh GPS when user returns to the app
      _loadLocation();
    }
  }

  void _startLiveClock() {
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (mounted) {
        _currentTimeNotifier.value = DateTime.now();
      }
    });
  }

  // --- LIVE DEVICE COMPASS LISTENER (Faces North, East, South, West in real-time) ---
  void _startCompassListener() {
    _magnetometerSub?.cancel();
    try {
      _magnetometerSub = magnetometerEvents.listen(
        (MagnetometerEvent event) {
          // Calculate heading angle in degrees (0 = North, 90 = East, 180 = South, 270 = West)
          double rad = math.atan2(event.y, event.x);
          double deg = rad * (180.0 / math.pi);
          if (deg < 0) deg += 360.0;

          String card = 'N';
          if (deg >= 337.5 || deg < 22.5) {
            card = 'N';
          } else if (deg >= 22.5 && deg < 67.5) {
            card = 'NE';
          } else if (deg >= 67.5 && deg < 112.5) {
            card = 'E';
          } else if (deg >= 112.5 && deg < 157.5) {
            card = 'SE';
          } else if (deg >= 157.5 && deg < 202.5) {
            card = 'S';
          } else if (deg >= 202.5 && deg < 247.5) {
            card = 'SW';
          } else if (deg >= 247.5 && deg < 292.5) {
            card = 'W';
          } else if (deg >= 292.5 && deg < 337.5) {
            card = 'NW';
          }

          if (mounted && (deg - _compassHeadingDegrees).abs() > 3.0) {
            setState(() {
              _compassHeadingDegrees = deg;
              _cardinalDirection = card;
            });
          }
        },
        onError: (e) => debugPrint('Compass note: $e'),
      );
    } catch (e) {
      debugPrint('Magnetometer unavailable: $e');
    }
  }


  void _loadLocation() async {
    final pos = await EmergencyDispatchService.getCurrentPosition();
    if (mounted && pos != null) {
      setState(() {
        _currentLat = pos.latitude;
        _currentLng = pos.longitude;
      });
      _mapController.move(LatLng(_currentLat, _currentLng), 16.0);
      _updateLocationName(pos.latitude, pos.longitude);
    }
  }

  // --- FETCH REVERSE GEOCODING (NOMINATIM) ---
  Future<void> _updateLocationName(double lat, double lng) async {
    if (lat == 0 && lng == 0) return;
    try {
      final url = 'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng&zoom=18&addressdetails=1';
      final response = await http.get(Uri.parse(url), headers: {'User-Agent': 'PyRakshaApp/2.0'}).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final address = data['address'] as Map<String, dynamic>? ?? {};
        
        final road = address['road'] ?? address['pedestrian'] ?? address['suburb'] ?? address['neighbourhood'] ?? '';
        final city = address['city'] ?? address['town'] ?? address['village'] ?? address['county'] ?? 'Unknown Area';
        final state = address['state'] ?? '';

        if (mounted) {
          setState(() {
            _locationPrimary = city.toString().isNotEmpty ? city.toString() : 'Unknown Area';
            _locationNear = road.toString().isNotEmpty ? road.toString() : state.toString();
          });
        }
      }
    } catch (e) {
      debugPrint('Reverse geocoding error: $e');
    }
  }



  // --- REAL-TIME GPS TRACKING (Updates when user moves > 10m) ---
  void _startRealtimeLocationTracking() {
    _positionStreamSub?.cancel();
    try {
      LocationSettings locationSettings;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        locationSettings = AndroidSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 5,
          forceLocationManager: true,
        );
      } else {
        locationSettings = const LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 5,
        );
      }

      _positionStreamSub = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position pos) {
          if (mounted) {
            final movedDist = Geolocator.distanceBetween(_currentLat, _currentLng, pos.latitude, pos.longitude);
            setState(() {
              _currentLat = pos.latitude;
              _currentLng = pos.longitude;
            });
            if (movedDist > 50) {
              _mapController.move(LatLng(pos.latitude, pos.longitude), 16.0);
              _updateLocationName(pos.latitude, pos.longitude);
            }
          }
        },
        onError: (e) => debugPrint('Realtime location note: $e'),
      );
    } catch (e) {
      debugPrint('Realtime geolocator error: $e');
    }
  }

  // --- OPEN INTERACTIVE IN-APP GOOGLE MAPS WINDOW ---
  void _openGoogleMaps() {
    HapticFeedback.lightImpact();
    LiveLocationMapModal.show(
      context,
      initialLat: _currentLat,
      initialLng: _currentLng,
      locationName: _locationPrimary,
      subLocation: _locationNear,
    );
  }

  // --- SYNC LOCATION BUTTON ---
  Future<void> _syncLocation() async {
    if (_isSyncingLocation) return;
    final granted = await PermissionGuardService.ensurePermission(
      context,
      type: AppPermissionType.location,
    );
    if (!granted) return;

    setState(() => _isSyncingLocation = true);
    HapticFeedback.lightImpact();
    try {
      final pos = await EmergencyDispatchService.getCurrentPosition();
      if (pos != null) {
        _currentLat = pos.latitude;
        _currentLng = pos.longitude;
        _mapController.move(LatLng(pos.latitude, pos.longitude), 16.0);
        await _updateLocationName(pos.latitude, pos.longitude);
        
        // Ensure we actually sync to Supabase so guardians can see it!
        final client = SupabaseService.client;
        final user = client?.auth.currentUser;
        if (client != null && user != null) {
          await client.from('profiles').update({
            'last_latitude': pos.latitude,
            'last_longitude': pos.longitude,
            'last_location_update': DateTime.now().toIso8601String(),
          }).eq('id', user.id);
        }
      }
    } catch (_) {}

    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() {
        _isSyncingLocation = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text('Location & orientation synced with GPS', style: GoogleFonts.urbanist(fontWeight: FontWeight.w700)),
            ],
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.primaryPinkDark(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
      );
    }
  }

  void _loadContacts() async {
    final list = await EmergencyDispatchService.getStoredContacts();
    if (mounted) {
      setState(() => _contacts = list);
    }
  }

  // --- FLOW B: THE SHAKE DEFENSE SYSTEM ---
  void _startShakeListener() {
    _accelerometerSub?.cancel();
    if (!_isShakeEnabled) return;

    try {
      _accelerometerSub = userAccelerometerEvents.listen(
        (event) {
          final totalG = event.x.abs() + event.y.abs() + event.z.abs();
          if (totalG > 26.0) {
            final now = DateTime.now();
            if (now.difference(_lastShakeTime).inMilliseconds < 800) {
              _shakeCount++;
            } else {
              _shakeCount = 1;
            }
            _lastShakeTime = now;

            if (_shakeCount >= 3) {
              _shakeCount = 0;
              _showShakeSafeguardPrompt();
            }
          }
        },
        onError: (err) {
          debugPrint('Accelerometer note: $err');
        },
        cancelOnError: false,
      );
    } catch (e) {
      debugPrint('Accelerometer unavailable: $e');
    }
  }

  void _showShakeSafeguardPrompt() {
    HapticFeedback.heavyImpact();
    int countdown = 20;
    Timer? countdownTimer;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final palette = ThemeService.getPalette(ThemeService().currentMode);
            countdownTimer ??= Timer.periodic(const Duration(seconds: 1), (t) {
              if (countdown > 1) {
                setDialogState(() => countdown--);
              } else {
                t.cancel();
                Navigator.of(dialogCtx, rootNavigator: true).pop();
                _triggerFullSOS(source: 'shake_gesture');
              }
            });

            return AlertDialog(
              backgroundColor: palette.surfaceCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: palette.primaryAccent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.vibration, color: palette.primaryAccent, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Shake Detected!',
                      style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: palette.textTitle, fontSize: 18),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Emergency SOS dispatching in:',
                    style: GoogleFonts.urbanist(color: palette.textMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: palette.primaryAccent, width: 3),
                    ),
                    child: Center(
                      child: Text(
                        '$countdown',
                        style: GoogleFonts.urbanist(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: palette.primaryAccent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Accidental shake? Tap Cancel below to abort.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.urbanist(color: palette.textMuted, fontSize: 12),
                  ),
                ],
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: palette.primaryAccent),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          countdownTimer?.cancel();
                          Navigator.of(dialogCtx, rootNavigator: true).pop();
                        },
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: palette.primaryAccent),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: palette.primaryAccent,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          countdownTimer?.cancel();
                          Navigator.of(dialogCtx, rootNavigator: true).pop();
                          _triggerFullSOS(source: 'shake_send_now');
                        },
                        child: Text(
                          'Send Now',
                          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    ).then((_) => countdownTimer?.cancel());
  }

  // --- FULL SOS DISPATCH ---
  void _triggerFullSOS({String source = 'sos_button'}) async {
    HapticFeedback.heavyImpact();
    final palette = ThemeService.getPalette(ThemeService().currentMode);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: palette.primaryAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Row(
          children: [
            const Icon(Icons.shield, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Emergency SOS Dispatched to all Loved Ones!',
                style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );

    await EmergencyDispatchService.executeEmergencySOS(
      triggerMethod: source,
      customAddress: 'You are at $_locationPrimary near $_locationNear',
    );
  }

  // --- FLOW D: GRANULAR SOS DISPATCH (Tab 1) ---
  void _showSpecificSOSDialog() {
    _specificSosRemaining = 15;
    Timer? countdownTimer;

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final palette = ThemeService.getPalette(ThemeService().currentMode);
            countdownTimer ??= Timer.periodic(const Duration(seconds: 1), (t) {
              if (_specificSosRemaining > 1) {
                setDialogState(() => _specificSosRemaining--);
              } else {
                t.cancel();
                Navigator.of(dialogCtx, rootNavigator: true).pop();
                _triggerFullSOS(source: 'specific_sos_timeout');
              }
            });

            return AlertDialog(
              backgroundColor: palette.surfaceCard,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Send SOS to who?',
                    style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: palette.textTitle, fontSize: 18),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: palette.primaryAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      '${_specificSosRemaining}s',
                      style: GoogleFonts.urbanist(
                        color: palette.primaryAccent,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Tap a specific contact, or auto-escalates to ALL in ${_specificSosRemaining}s:',
                      style: GoogleFonts.urbanist(fontSize: 12, color: palette.textMuted),
                    ),
                    const SizedBox(height: 12),
                    if (_contacts.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          'No specific contacts saved. Auto-alerting primary guardians.',
                          style: GoogleFonts.urbanist(color: palette.textMuted, fontSize: 12),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _contacts.length,
                          separatorBuilder: (ctx, i) => const SizedBox(height: 8),
                          itemBuilder: (ctx, i) {
                            final c = _contacts[i];
                            return ListTile(
                              tileColor: palette.bgPrimary.withValues(alpha: 0.5),
                              dense: true,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              leading: CircleAvatar(
                                radius: 16,
                                backgroundColor: palette.primaryAccent,
                                child: Text(c.name.isNotEmpty ? c.name[0] : '?', style: const TextStyle(color: Colors.white, fontSize: 13)),
                              ),
                              title: Text(c.name, style: GoogleFonts.urbanist(fontWeight: FontWeight.w700, fontSize: 14, color: palette.textTitle)),
                              subtitle: Text('${c.relation} • ${c.phone}', style: GoogleFonts.urbanist(fontSize: 11, color: palette.textMuted)),
                              trailing: Icon(Icons.send_rounded, color: palette.primaryAccent, size: 18),
                              onTap: () {
                                countdownTimer?.cancel();
                                Navigator.of(dialogCtx, rootNavigator: true).pop();
                                EmergencyDispatchService.executeEmergencySOS(
                                  triggerMethod: 'specific_contact_${c.id}',
                                );
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    ).then((_) => countdownTimer?.cancel());
  }

  // --- FLOW A: STEALTH 2-SECOND HOLD LOGIC (Bento Block 4) ---
  void _startStealthHold() {
    _stealthHoldProgress = 0.0;
    _stealthProgressTimer = Timer.periodic(const Duration(milliseconds: 50), (t) {
      setState(() {
        _stealthHoldProgress += 0.05 / 2.0; // 2 seconds
        if (_stealthHoldProgress >= 1.0) _stealthHoldProgress = 1.0;
      });
    });

    _stealthHoldTimer = Timer(const Duration(seconds: 2), () {
      HapticFeedback.heavyImpact();
      _cancelStealthHold();
      widget.onOpenStealthMode();
    });
  }

  void _cancelStealthHold() {
    _stealthHoldTimer?.cancel();
    _stealthProgressTimer?.cancel();
    setState(() => _stealthHoldProgress = 0.0);
  }

  // --- FLOW C: FAKE CALL EXECUTION MENU (Bento Block 3) ---
  void _showFakeCallModal() {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceWhite(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryPink(context).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.phone_in_talk_rounded, color: AppTheme.primaryPink(context), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Fake A Call',
                    style: GoogleFonts.urbanist(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Simulate an OS-native incoming call to discreetly exit a situation.',
                style: GoogleFonts.urbanist(color: AppTheme.textMuted(context), fontSize: 12, height: 1.3),
              ),
              const SizedBox(height: 16),
              // Option 1: Right Now
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPink(context),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const FakeCallScreen()));
                  },
                  icon: const Icon(Icons.phone_in_talk_rounded, color: Colors.white, size: 16),
                  label: Text(
                    'Trigger Incoming Call Now',
                    style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Option 2: Open Control Room Setup
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: AppTheme.primaryPink(context), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, SmoothPageRoute(page: const ControlRoomScreen()));
                  },
                  icon: Icon(Icons.tune_rounded, color: AppTheme.primaryPink(context), size: 16),
                  label: Text(
                    'Customize in Control Room',
                    style: GoogleFonts.urbanist(color: AppTheme.primaryPink(context), fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- TRANSIT RIDE GUARD MODAL ---
  void _showTransitRideModal() {
    final palette = ThemeService.getPalette(ThemeService().currentMode);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [BoxShadow(color: const Color(0xFF00B4D8).withValues(alpha: 0.2), blurRadius: 25, offset: const Offset(0, -6))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(color: const Color(0xFF00B4D8).withValues(alpha: 0.3), borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF00B4D8).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.directions_car_rounded, color: Color(0xFF00B4D8), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Transit Commute Companion',
                        style: GoogleFonts.urbanist(fontSize: 19, fontWeight: FontWeight.w900, color: palette.textTitle),
                      ),
                      Text(
                        'Smart Plate OCR & 1km Peer Safety Network',
                        style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // 1km Anonymous Mesh Status
              InkWell(
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.push(context, SmoothPageRoute(page: const WhisperNetworkScreen()));
                },
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00B4D8).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFF00B4D8).withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.wifi_tethering_rounded, color: Color(0xFF00B4D8), size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '1km Anonymous Peer Network ➔',
                                  style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w900, color: palette.isDark ? const Color(0xFF00D2FF) : const Color(0xFF007799)),
                                ),
                                Icon(Icons.arrow_forward_ios_rounded, size: 12, color: palette.isDark ? const Color(0xFF00D2FF) : const Color(0xFF007799)),
                              ],
                            ),
                            Text(
                              '3 active verified anonymous peers near you in $_locationPrimary. Tap to open Radar & Whisper map.',
                              style: GoogleFonts.urbanist(fontSize: 11, color: palette.textMuted, height: 1.2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Quick Action: Snap Vehicle Plate
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00B4D8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, SmoothPageRoute(page: const TransitLogScreen()));
                  },
                  icon: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 18),
                  label: Text(
                    'Open Plate OCR & Transit Log',
                    style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- AUDIO VAULT MODAL ---
  void _showAudioVaultModal() {
    final palette = ThemeService.getPalette(ThemeService().currentMode);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [BoxShadow(color: const Color(0xFFE91E63).withValues(alpha: 0.2), blurRadius: 25, offset: const Offset(0, -6))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(color: const Color(0xFFE91E63).withValues(alpha: 0.3), borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE91E63).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.lock_rounded, color: Color(0xFFE91E63), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Encrypted Black Box Vault',
                        style: GoogleFonts.urbanist(fontSize: 19, fontWeight: FontWeight.w900, color: palette.textTitle),
                      ),
                      Text(
                        'PIN Encrypted Evidence Vault & Panic Wipe',
                        style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE91E63).withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shield_rounded, color: Color(0xFFE91E63), size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Status: AES-256 Armed & Standing By',
                            style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w800, color: palette.isDark ? const Color(0xFFFF6B81) : const Color(0xFFB50838)),
                          ),
                          Text(
                            'Ambient audio clips, GPS waypoints, and transit logs are securely encrypted. 1-Tap Panic Wipe available.',
                            style: GoogleFonts.urbanist(fontSize: 11, color: palette.textMuted, height: 1.2),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE91E63),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, SmoothPageRoute(page: const BlackBoxVaultScreen()));
                  },
                  icon: const Icon(Icons.lock_open_rounded, color: Colors.white, size: 18),
                  label: Text(
                    'Open Encrypted Vault (PIN Protected)',
                    style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- DIGITAL SHIELD MODAL ---
  void _showDigitalShieldModal() {
    final palette = ThemeService.getPalette(ThemeService().currentMode);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [BoxShadow(color: const Color(0xFF845EC2).withValues(alpha: 0.2), blurRadius: 25, offset: const Offset(0, -6))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(color: const Color(0xFF845EC2).withValues(alpha: 0.3), borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF845EC2).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.shield_rounded, color: Color(0xFF845EC2), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Digital Shield & Privacy Hub',
                        style: GoogleFonts.urbanist(fontSize: 19, fontWeight: FontWeight.w900, color: palette.textTitle),
                      ),
                      Text(
                        'Cyber Takedowns, Stalkerware & Sanctuary Care',
                        style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Instant access to Indian cyber-safety remedies, StopNCII takedowns, stalkerware checks, and vetted pro-bono lawyers & trauma support.',
                style: GoogleFonts.urbanist(color: palette.textMuted, fontSize: 12, height: 1.3),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF845EC2),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, SmoothPageRoute(page: const DigitalShieldScreen()));
                  },
                  icon: const Icon(Icons.security_rounded, color: Colors.white, size: 18),
                  label: Text(
                    'Open Digital Shield & Takedown Hub',
                    style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF845EC2), width: 1.4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, SmoothPageRoute(page: const SanctuaryDirectoryScreen()));
                  },
                  icon: const Icon(Icons.volunteer_activism_rounded, color: Color(0xFF845EC2), size: 16),
                  label: Text(
                    'The Sanctuary • Vetted Care Directory',
                    style: GoogleFonts.urbanist(color: const Color(0xFF845EC2), fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // --- LEGAL RIGHTS & ZERO FIR MODAL ---
  void _showLegalRightsModal() {
    final palette = ThemeService.getPalette(ThemeService().currentMode);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
          decoration: BoxDecoration(
            color: palette.surfaceCard,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [BoxShadow(color: const Color(0xFFFF9671).withValues(alpha: 0.2), blurRadius: 25, offset: const Offset(0, -6))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(color: const Color(0xFFFF9671).withValues(alpha: 0.3), borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF9671).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.gavel_rounded, color: Color(0xFFFF9671), size: 22),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rights & Legal Blueprints',
                        style: GoogleFonts.urbanist(fontSize: 19, fontWeight: FontWeight.w900, color: palette.textTitle),
                      ),
                      Text(
                        'Zero FIR, Sunset Arrest & The Bureaucracy Guide',
                        style: GoogleFonts.urbanist(fontSize: 11.5, color: palette.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF9671),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, SmoothPageRoute(page: const RightsResourcesScreen()));
                  },
                  icon: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 18),
                  label: Text(
                    'Explore Legal Rights & Helplines',
                    style: GoogleFonts.urbanist(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFFF9671), width: 1.4),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.push(context, SmoothPageRoute(page: const BureaucracyFlowchartScreen()));
                  },
                  icon: const Icon(Icons.account_tree_rounded, color: Color(0xFFFF9671), size: 16),
                  label: Text(
                    'Interactive Decision Flowcharts',
                    style: GoogleFonts.urbanist(color: const Color(0xFFFF9671), fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        final palette = ThemeService.getPalette(themeMode);

        return ValueListenableBuilder<AppLanguage>(
          valueListenable: LanguageService().languageNotifier,
          builder: (context, currentLang, _) {
            final l = LanguageService();

            return Scaffold(
              backgroundColor: Colors.transparent,
              body: FloatingHeartsBackground(
                child: SafeArea(
                  child: Stack(
                    children: [
                  // 1. SCROLLABLE DASHBOARD CONTENT
                  SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(left: 16, right: 16, top: 10, bottom: 85),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Symmetrical Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Left: Settings
                            GestureDetector(
                              onTap: () {
                                Navigator.push(context, SmoothPageRoute(page: const SettingsScreen()));
                              },
                              child: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: palette.surfaceCard,
                                  shape: BoxShape.circle,
                                  boxShadow: [palette.cardShadow],
                                  border: Border.all(color: palette.cardBorder, width: 1.0),
                                ),
                                child: Icon(Icons.settings_outlined, size: 22, color: palette.textTitle),
                              ),
                            ),
                            
                            // Center: PyRaksha Branding
                            GestureDetector(
                              onTap: () => SafetyFeaturesBottomSheet.show(
                                context,
                                onOpenStealth: widget.onOpenStealthMode,
                                onOpenHavens: widget.onOpenHavens,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: palette.sosGradient,
                                      boxShadow: [
                                        BoxShadow(
                                          color: palette.sosGlow.withValues(alpha: 0.3),
                                          blurRadius: 10,
                                        ),
                                      ],
                                    ),
                                    child: const PyRakshaLogo(size: 24, color: Colors.white),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'PyRaksha',
                                    style: GoogleFonts.urbanist(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      color: palette.textTitle,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Right: Profile Avatar
                            ValueListenableBuilder<UserProfile?>(
                              valueListenable: AuthService().currentUser,
                              builder: (context, profile, _) {
                                return GestureDetector(
                                  onTap: () {
                                    Navigator.push(context, SmoothPageRoute(page: const ProfileScreen()));
                                  },
                                  child: UserAvatarView(
                                    avatarUrl: profile?.avatarUrl,
                                    avatarIndex: profile?.avatarIndex ?? 0,
                                    size: 44,
                                    borderColor: palette.primaryAccent,
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 20),
                        
                        // Centered Greeting & Time
                        ValueListenableBuilder<UserProfile?>(
                          valueListenable: AuthService().currentUser,
                          builder: (context, profile, _) {
                            final displayName = profile?.name ?? _userName;
                            final bool isVerified = profile?.isVerifiedWoman ?? false;

                            return Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${l.t('greeting')}, $displayName',
                                      style: GoogleFonts.urbanist(
                                        fontSize: 28,
                                        fontWeight: FontWeight.w900,
                                        color: palette.textTitle,
                                        letterSpacing: -0.6,
                                      ),
                                    ),
                                    if (isVerified) ...[
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: AppTheme.neonTeal.withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.verified_rounded, size: 18, color: AppTheme.neonTeal),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: palette.surfaceCard.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: ValueListenableBuilder<DateTime>(
                                    valueListenable: _currentTimeNotifier,
                                    builder: (context, currentTime, _) {
                                      return Text(
                                        DateFormat('EEEE, d MMMM • hh:mm a').format(currentTime),
                                        style: GoogleFonts.urbanist(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: palette.textMuted,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.surfaceCard,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [palette.cardShadow],
                            border: Border.all(color: palette.cardBorder, width: 1.0),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              GestureDetector(
                                onTap: _openGoogleMaps,
                                child: Container(
                                  width: double.infinity,
                                  height: 220,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(22),
                                    border: Border.all(color: palette.cardBorder, width: 2),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(22),
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: Transform.rotate(
                                            angle: -_compassHeadingDegrees * (math.pi / 180.0),
                                            alignment: Alignment.center,
                                            child: IgnorePointer(
                                              child: Transform.scale(
                                                scale: 1.5,
                                                child: FlutterMap(
                                                  mapController: _mapController,
                                                  options: MapOptions(
                                                    initialCenter: LatLng(_currentLat, _currentLng),
                                                    initialZoom: 16.0,
                                                    interactionOptions: const InteractionOptions(
                                                      flags: InteractiveFlag.none,
                                                    ),
                                                  ),
                                                children: [
                                                  TileLayer(
                                                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                                    userAgentPackageName: 'com.example.pyraksha_app',
                                                  ),
                                                  MarkerLayer(
                                                    markers: [
                                                      Marker(
                                                        point: LatLng(_currentLat, _currentLng),
                                                        width: 80,
                                                        height: 80,
                                                        child: AnimatedBuilder(
                                                          animation: _pulseController,
                                                          builder: (context, _) {
                                                            return Stack(
                                                              alignment: Alignment.center,
                                                              children: [
                                                                Container(
                                                                  width: 20 + (40 * _pulseController.value),
                                                                  height: 20 + (40 * _pulseController.value),
                                                                  decoration: BoxDecoration(
                                                                    shape: BoxShape.circle,
                                                                    color: AppTheme.primaryPink(context).withValues(alpha: 1.0 - _pulseController.value),
                                                                  ),
                                                                ),
                                                                Container(
                                                                  width: 20,
                                                                  height: 20,
                                                                  decoration: BoxDecoration(
                                                                    shape: BoxShape.circle,
                                                                    color: AppTheme.primaryPink(context),
                                                                    border: Border.all(color: Colors.white, width: 2),
                                                                  ),
                                                                ),
                                                              ],
                                                            );
                                                          }
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ), // FlutterMap
                                              ), // Transform.scale
                                            ), // IgnorePointer
                                          ), // Transform.rotate
                                        ), // Positioned.fill
                                        Positioned(
                                          top: 10,
                                          left: 10,
                                          right: 70,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: palette.mapHeaderPill.withValues(alpha: 0.94),
                                              borderRadius: BorderRadius.circular(14),
                                              boxShadow: [palette.cardShadow],
                                              border: Border.all(color: palette.cardBorder, width: 0.8),
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        _locationNear,
                                                        style: GoogleFonts.urbanist(
                                                          fontSize: 14,
                                                          fontWeight: FontWeight.w900,
                                                          color: palette.textTitle,
                                                        ),
                                                        maxLines: 1,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      Text(
                                                        'near $_locationPrimary • Tap for Maps ↗',
                                                        style: GoogleFonts.urbanist(
                                                          fontSize: 10.5,
                                                          fontWeight: FontWeight.w700,
                                                          color: palette.textMuted,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: palette.primaryAccent.withValues(alpha: 0.12),
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(Icons.explore_rounded, size: 12, color: palette.primaryAccent),
                                                      const SizedBox(width: 3),
                                                      Text(
                                                        _cardinalDirection,
                                                        style: GoogleFonts.urbanist(
                                                          fontSize: 11,
                                                          fontWeight: FontWeight.w900,
                                                          color: palette.primaryAccent,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          left: 0,
                                          right: 0,
                                          top: 0,
                                          bottom: 0,
                                          child: Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  width: 36,
                                                  height: 42,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: palette.sosGlow,
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: Colors.black.withValues(alpha: 0.25),
                                                        blurRadius: 8,
                                                        offset: const Offset(0, 4),
                                                      ),
                                                    ],
                                                  ),
                                                  child: Center(
                                                    child: Container(
                                                      width: 22,
                                                      height: 22,
                                                      decoration: const BoxDecoration(
                                                        shape: BoxShape.circle,
                                                        color: Colors.white,
                                                      ),
                                                      child: Icon(
                                                        Icons.favorite,
                                                        color: palette.sosGlow,
                                                        size: 13,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          right: 0,
                                          bottom: 0,
                                          child: GestureDetector(
                                            onTap: _syncLocation,
                                            child: ClipPath(
                                              clipper: AngledCutoutClipper(),
                                              child: Container(
                                                padding: const EdgeInsets.only(left: 22, right: 14, top: 9, bottom: 9),
                                                decoration: BoxDecoration(
                                                  color: palette.mapHeaderPill,
                                                  boxShadow: [palette.cardShadow],
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    _isSyncingLocation
                                                        ? SizedBox(
                                                            width: 13,
                                                            height: 13,
                                                            child: CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              valueColor: AlwaysStoppedAnimation<Color>(palette.primaryAccent),
                                                            ),
                                                          )
                                                        : Icon(Icons.sync_rounded, size: 15, color: palette.primaryAccent),
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      'SYNC LOCATION',
                                                      style: GoogleFonts.urbanist(
                                                        fontSize: 11,
                                                        fontWeight: FontWeight.w900,
                                                        color: palette.primaryAccent,
                                                        letterSpacing: 0.5,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 3),
                                                    Icon(Icons.north_east_rounded, size: 12, color: palette.primaryAccent),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => setState(() => _isSharingWhereabouts = !_isSharingWhereabouts),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                        decoration: BoxDecoration(
                                          color: palette.bgPrimary,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: _isSharingWhereabouts ? palette.primaryAccent.withValues(alpha: 0.4) : palette.cardBorder,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              _isSharingWhereabouts ? Icons.share_location : Icons.location_off,
                                              size: 16,
                                              color: _isSharingWhereabouts ? palette.primaryAccent : palette.textMuted,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                _isSharingWhereabouts ? l.t('sharing_active') : l.t('sharing_off'),
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l.t('quick_tools'),
                          style: GoogleFonts.urbanist(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: palette.textTitle,
                          ),
                        ),
                        const SizedBox(height: 8),
                        
                        // SANCTUARIES MAP FULL-WIDTH BLOCK
                        GestureDetector(
                          onTap: () {
                            Navigator.push(context, SmoothPageRoute(page: const SafeMapScreen()));
                          },
                          child: Container(
                            width: double.infinity,
                            height: 90,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  palette.primaryAccent.withValues(alpha: 0.15),
                                  const Color(0xFF3B82F6).withValues(alpha: 0.15)
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [palette.cardShadow],
                              border: Border.all(color: palette.primaryAccent.withValues(alpha: 0.3), width: 1.5),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: palette.primaryAccent,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: palette.primaryAccent.withValues(alpha: 0.4),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      )
                                    ],
                                  ),
                                  child: const Icon(Icons.map_rounded, color: Colors.white, size: 24),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Nearby Safe Places Map',
                                        style: GoogleFonts.urbanist(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: palette.textTitle,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Live Police, NGOs & Shelters within 10km',
                                        style: GoogleFonts.urbanist(
                                          fontSize: 12,
                                          color: palette.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(Icons.arrow_forward_ios_rounded, color: palette.primaryAccent, size: 16),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // EXTENDED ASYMMETRICAL 4-ROW BENTO GRID
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // LEFT COLUMN (Flex: 6) - [Tall 155, Short 105, Tall 140, Short 105]
                            Expanded(
                              flex: 6,
                              child: Column(
                                children: [
                                  // Block 1: EMERGENCY SOS (Tall)
                                  GestureDetector(
                                    onTap: () => _triggerFullSOS(source: 'bento_block1_sos'),
                                    child: Container(
                                      width: double.infinity,
                                      height: 160,
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        gradient: palette.sosGradient,
                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [
                                          BoxShadow(
                                            color: palette.sosGlow.withValues(alpha: 0.35),
                                            blurRadius: 20,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.white.withValues(alpha: 0.25),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.touch_app_rounded, color: Colors.white, size: 22),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l.t('emergency_sos_title'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w900,
                                                  color: Colors.white,
                                                  letterSpacing: 0.3,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                l.t('emergency_sos_sub'),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 10,
                                                  color: Colors.white.withValues(alpha: 0.9),
                                                  height: 1.15,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Block 3: Fake A Call (Short)
                                  GestureDetector(
                                    onTap: _showFakeCallModal,
                                    child: Container(
                                      width: double.infinity,
                                      height: 116,
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        color: palette.surfaceCard,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(color: palette.cardBorder, width: 0.8),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: palette.primaryAccent.withValues(alpha: 0.12),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(Icons.phone_in_talk_rounded, color: palette.primaryAccent, size: 17),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l.t('fake_call_title'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                              Text(
                                                l.t('fake_call_sub'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 10, color: palette.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Block 5: Transit Ride Guard (Tall)
                                  GestureDetector(
                                    onTap: _showTransitRideModal,
                                    child: Container(
                                      width: double.infinity,
                                      height: 145,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: palette.transitBg,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(color: palette.transitIconColor.withValues(alpha: 0.25), width: 1.2),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: palette.transitIconBg,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(Icons.directions_car_rounded, color: palette.transitIconColor, size: 17),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: palette.transitPillBg,
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  l.t('mesh_active'),
                                                  style: GoogleFonts.urbanist(fontSize: 9, fontWeight: FontWeight.w800, color: palette.transitPillText),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l.t('transit_watch_title'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                              Text(
                                                l.t('transit_watch_sub'),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 9.5, color: palette.textMuted, height: 1.15),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Block 7: Digital Shield (Short)
                                  GestureDetector(
                                    onTap: _showDigitalShieldModal,
                                    child: Container(
                                      width: double.infinity,
                                      height: 116,
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        color: palette.surfaceCard,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(color: palette.cardBorder, width: 0.8),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF845EC2).withValues(alpha: 0.12),
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.shield_rounded, color: Color(0xFF845EC2), size: 17),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l.t('digital_shield_title'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                              Text(
                                                l.t('digital_shield_sub_short'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 10, color: palette.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Block 9: Loved Ones Network (Short)
                                  GestureDetector(
                                    onTap: () => Navigator.push(context, SmoothPageRoute(page: const LovedOnesScreen())),
                                    child: Container(
                                      width: double.infinity,
                                      height: 116,
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        color: palette.surfaceCard,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(color: palette.cardBorder, width: 0.8),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: (palette.isDark ? const Color(0xFF00E5FF) : const Color(0xFF00B4D8)).withValues(alpha: 0.12),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(Icons.favorite_rounded, color: palette.isDark ? const Color(0xFF00E5FF) : const Color(0xFF00B4D8), size: 17),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'My Emergency Contacts',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                              Text(
                                                'Manage Safety Net',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 10, color: palette.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),

                            // RIGHT COLUMN (Flex: 5) - [Short 116, Tall 160, Short 116, Tall 145]
                            Expanded(
                              flex: 5,
                              child: Column(
                                children: [
                                  // Block 2: Choose Guardian (Short)
                                  GestureDetector(
                                    onTap: () {
                                      Navigator.push(context, SmoothPageRoute(page: const GuardianRequestsScreen()));
                                    },
                                    child: Container(
                                      width: double.infinity,
                                      height: 116,
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        color: palette.surfaceCard,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(color: palette.cardBorder, width: 0.8),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: (palette.isDark ? const Color(0xFF00E5FF) : const Color(0xFF00B4D8)).withValues(alpha: 0.12),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(Icons.shield_rounded, color: palette.isDark ? const Color(0xFF00E5FF) : const Color(0xFF00B4D8), size: 17),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Choose Guardian',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                              Text(
                                                'Link with protector',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 10, color: palette.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Block 4: Stealth (Hold 2s) (Tall)
                                  GestureDetector(
                                    onTapDown: (_) => _startStealthHold(),
                                    onTapUp: (_) => _cancelStealthHold(),
                                    onTapCancel: () => _cancelStealthHold(),
                                    child: Container(
                                      width: double.infinity,
                                      height: 160,
                                      padding: const EdgeInsets.all(13),
                                      decoration: BoxDecoration(
                                        color: palette.stealthBg,
                                        borderRadius: BorderRadius.circular(24),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(
                                          color: _stealthHoldProgress > 0 ? palette.primaryAccent : palette.cardBorder,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(7),
                                                decoration: BoxDecoration(
                                                  color: palette.stealthIconBg,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(Icons.calculate_outlined, color: palette.stealthIconColor, size: 19),
                                              ),
                                              if (_stealthHoldProgress > 0)
                                                SizedBox(
                                                  width: 34,
                                                  height: 34,
                                                  child: CircularProgressIndicator(
                                                    value: _stealthHoldProgress,
                                                    strokeWidth: 2.5,
                                                    valueColor: AlwaysStoppedAnimation<Color>(palette.primaryAccent),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l.t('stealth_mode_title'),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                  height: 1.15,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                l.t('stealth_mode_sub'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 10, color: palette.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Block 6: Audio Evidence Vault (Short)
                                  GestureDetector(
                                    onTap: _showAudioVaultModal,
                                    child: Container(
                                      width: double.infinity,
                                      height: 116,
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        color: palette.audioVaultBg,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(color: palette.cardBorder, width: 0.8),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(6),
                                            decoration: BoxDecoration(
                                              color: palette.audioVaultIconBg,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(Icons.mic_rounded, color: palette.audioVaultIconColor, size: 17),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l.t('audio_vault_title'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                              Text(
                                                l.t('audio_vault_sub'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 10, color: palette.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Block 8: Rights & Zero FIR (Tall)
                                  GestureDetector(
                                    onTap: _showLegalRightsModal,
                                    child: Container(
                                      width: double.infinity,
                                      height: 145,
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: palette.legalGuideBg,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(color: palette.legalGuideIconColor.withValues(alpha: 0.25), width: 1.2),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: palette.legalGuideIconBg,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(Icons.gavel_rounded, color: palette.legalGuideIconColor, size: 17),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: palette.legalGuidePillBg,
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  'IPC & 181',
                                                  style: GoogleFonts.urbanist(fontSize: 9, fontWeight: FontWeight.w800, color: palette.legalGuidePillText),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l.t('rights_flowchart_title'),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                              Text(
                                                l.t('rights_flowchart_sub'),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 9.5, color: palette.textMuted, height: 1.15),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),

                                  // Block 10: Live Whereabouts (Short)
                                  GestureDetector(
                                    onTap: () {
                                      final current = AuthService().profile ?? UserProfile.defaultProfile();
                                      final newState = !current.isLocationSharingEnabled;
                                      AuthService().updateProfile(current.copyWith(isLocationSharingEnabled: newState));
                                      setState(() {}); // Refresh to update the subtitle
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            newState ? '✓ Live Whereabouts Sharing: ACTIVE — Guardians can see your location' : '✕ Live Whereabouts Sharing: PAUSED — Guardians cannot track you',
                                            style: GoogleFonts.urbanist(fontWeight: FontWeight.w700),
                                          ),
                                          backgroundColor: palette.primaryAccent,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                    child: Container(
                                      width: double.infinity,
                                      height: 116,
                                      padding: const EdgeInsets.all(11),
                                      decoration: BoxDecoration(
                                        color: palette.surfaceCard,
                                        borderRadius: BorderRadius.circular(22),
                                        boxShadow: [palette.cardShadow],
                                        border: Border.all(color: palette.cardBorder, width: 0.8),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(6),
                                                decoration: BoxDecoration(
                                                  color: (palette.isDark ? const Color(0xFF00F0FF) : const Color(0xFF9C27B0)).withValues(alpha: 0.12),
                                                  shape: BoxShape.circle,
                                                ),
                                                child: Icon(Icons.share_location_rounded, color: palette.isDark ? const Color(0xFF00F0FF) : const Color(0xFF9C27B0), size: 17),
                                              ),
                                              // Live indicator dot
                                              Container(
                                                width: 8, height: 8,
                                                decoration: BoxDecoration(
                                                  color: (AuthService().profile?.isLocationSharingEnabled ?? false) ? AppTheme.successGreen : AppTheme.textMuted(context),
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                            ],
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Live Whereabouts',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: palette.textTitle,
                                                ),
                                              ),
                                              Text(
                                                (AuthService().profile?.isLocationSharingEnabled ?? false)
                                                    ? 'Sharing with Guardians ✓'
                                                    : 'Tap to share location',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.urbanist(fontSize: 10, color: palette.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        

                      ],
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                      decoration: BoxDecoration(
                        color: palette.bottomDockBg.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(50),
                        boxShadow: [palette.cardShadow],
                        border: Border.all(color: palette.bottomDockBorder, width: 1.5),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Tab 0: ● SOS (Granular SOS with 15s auto-send)
                          _buildNavPill(
                            icon: Icons.radio_button_checked,
                            label: l.t('nav_sos'),
                            isActive: false,
                            palette: palette,
                            onTap: _showSpecificSOSDialog,
                          ),
                          _buildNavPill(
                            icon: Icons.shield_outlined,
                            label: l.t('nav_havens'),
                            isActive: false,
                            palette: palette,
                            onTap: widget.onOpenHavens,
                          ),

                          _buildNavPill(
                            icon: Icons.vibration,
                            label: l.t('nav_shake'),
                            isActive: _isShakeEnabled,
                            isToggle: true,
                            palette: palette,
                            onTap: () {
                              setState(() {
                                _isShakeEnabled = !_isShakeEnabled;
                                _startShakeListener();
                              });
                            },
                          ),
                          _buildNavPill(
                            icon: Icons.call,
                            label: l.t('nav_call'),
                            isActive: false,
                            palette: palette,
                            onTap: () => EmergencyDispatchService.dialEmergency(),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  },
);
  }

  Widget _buildNavPill({
    required IconData icon,
    required String label,
    required bool isActive,
    bool isToggle = false,
    required AppThemePalette palette,
    required VoidCallback onTap,
  }) {
    Color bg = Colors.transparent;
    Color fg = palette.dockInactiveText;

    if (isToggle) {
      bg = isActive ? palette.dockActiveBg : Colors.transparent;
      fg = isActive ? palette.dockActiveText : palette.dockInactiveText;
    }

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: fg),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.urbanist(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- ANGLED CUTOUT CLIPPER ---
class AngledCutoutClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.moveTo(14, 0); // diagonal slant top-left
    path.lineTo(size.width, 0);
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

// --- EXACT LOCATION NEIGHBORHOOD PAINTER (Vector Streets, Navigation Routes & Leaves) ---
class ExactLocationNeighborhoodPainter extends CustomPainter {
  final double centerLat;
  final double centerLng;
  final List<List<MapCoordinate>> realRoads;
  final List<List<MapCoordinate>> realBuildings;
  final double pulseValue;
  final AppThemePalette palette;

  ExactLocationNeighborhoodPainter({
    required this.centerLat,
    required this.centerLng,
    required this.realRoads,
    required this.realBuildings,
    this.pulseValue = 0.0,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final center = Offset(w * 0.5, h * 0.5);

    final expandedRect = Rect.fromCenter(
      center: center,
      width: w * 1.8,
      height: h * 1.8,
    );

    // 1. Terrain Base
    final bgPaint = Paint()..color = palette.mapBackground;
    canvas.drawRect(expandedRect, bgPaint);

    // 2. Soft Building Block Plots (#FFFFFF / #FAF6F0 / #1C1E26)
    final buildingFillColor = palette.isDark
        ? const Color(0xFF191B24)
        : (palette.mode == AppThemeMode.warmClay ? const Color(0xFFFAF6F0) : Colors.white.withValues(alpha: 0.85));
    final buildingBorderColor = palette.isDark
        ? const Color(0xFF222634)
        : (palette.mode == AppThemeMode.warmClay ? const Color(0xFFE8DFD3) : const Color(0xFFF0E0E6));

    final buildingFill = Paint()
      ..color = buildingFillColor
      ..style = PaintingStyle.fill;
    final buildingBorder = Paint()
      ..color = buildingBorderColor
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;

    final List<Rect> buildingPlots = [
      Rect.fromLTWH(w * 0.08, h * 0.06, w * 0.28, h * 0.22),
      Rect.fromLTWH(w * 0.44, h * 0.04, w * 0.32, h * 0.20),
      Rect.fromLTWH(w * 0.82, h * 0.08, w * 0.26, h * 0.24),
      Rect.fromLTWH(w * 0.12, h * 0.36, w * 0.24, h * 0.24),
      Rect.fromLTWH(w * 0.76, h * 0.38, w * 0.26, h * 0.22),
      Rect.fromLTWH(w * 0.06, h * 0.68, w * 0.28, h * 0.26),
      Rect.fromLTWH(w * 0.72, h * 0.66, w * 0.32, h * 0.28),
    ];

    for (final rect in buildingPlots) {
      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));
      canvas.drawRRect(rrect, buildingFill);
      canvas.drawRRect(rrect, buildingBorder);
    }

    // 3. Park / Green Zone (Soft rounded polygon)
    final parkColor = palette.isDark
        ? const Color(0xFF152238)
        : (palette.mode == AppThemeMode.warmClay
            ? const Color(0xFFE5D5C5).withValues(alpha: 0.75)
            : const Color(0xFFFFB6C1).withValues(alpha: 0.45));
    final parkPaint = Paint()
      ..color = parkColor
      ..style = PaintingStyle.fill;
    final parkPath = Path()
      ..addRRect(RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.62, h * 0.60, w * 0.42, h * 0.38),
        const Radius.circular(20),
      ));
    canvas.drawPath(parkPath, parkPaint);

    // 4. Street Avenues (Realistic Underlay + Street Surface)
    final roadUnderlayColor = palette.isDark
        ? const Color(0xFF101218)
        : (palette.mode == AppThemeMode.warmClay ? const Color(0xFFDFD5C6) : const Color(0xFFEBDDE2));
    final roadSurfaceColor = palette.isDark
        ? const Color(0xFF222634)
        : (palette.mode == AppThemeMode.warmClay ? const Color(0xFFFFFDF9) : Colors.white);

    final roadUnderlayPaint = Paint()
      ..color = roadUnderlayColor
      ..strokeWidth = 9.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final roadSurfacePaint = Paint()
      ..color = roadSurfaceColor
      ..strokeWidth = 6.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final crossRoadUnderlayPaint = Paint()
      ..color = roadUnderlayColor
      ..strokeWidth = 6.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final crossRoadSurfacePaint = Paint()
      ..color = roadSurfaceColor
      ..strokeWidth = 4.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Diagonal Avenues
    final List<Path> mainAvenues = [
      Path()..moveTo(-w * 0.2, h * 0.30)..lineTo(w * 1.2, -h * 0.05),
      Path()..moveTo(-w * 0.2, h * 0.52)..lineTo(w * 1.2, h * 0.18),
      Path()..moveTo(-w * 0.2, h * 0.80)..lineTo(w * 1.2, h * 0.46),
      Path()..moveTo(-w * 0.2, h * 1.08)..lineTo(w * 1.2, h * 0.74),
    ];

    // Cross Streets
    final List<Path> crossStreets = [
      Path()..moveTo(w * 0.10, -h * 0.2)..lineTo(w * 0.48, h * 1.2),
      Path()..moveTo(w * 0.42, -h * 0.2)..lineTo(w * 0.80, h * 1.2),
      Path()..moveTo(w * 0.74, -h * 0.2)..lineTo(w * 1.12, h * 1.2),
    ];

    for (final p in mainAvenues) {
      canvas.drawPath(p, roadUnderlayPaint);
    }
    for (final p in crossStreets) {
      canvas.drawPath(p, crossRoadUnderlayPaint);
    }
    for (final p in mainAvenues) {
      canvas.drawPath(p, roadSurfacePaint);
    }
    for (final p in crossStreets) {
      canvas.drawPath(p, crossRoadSurfacePaint);
    }

    // 5. Overpass Real Roads if loaded
    if (realRoads.isNotEmpty) {
      const delta = 0.006;
      final minLat = centerLat - delta;
      final maxLat = centerLat + delta;
      final minLng = centerLng - delta;
      final maxLng = centerLng + delta;

      for (final road in realRoads) {
        if (road.length < 2) continue;
        final p = Path();
        bool first = true;
        for (final pt in road) {
          final nx = (pt.lon - minLng) / (maxLng - minLng);
          final ny = 1.0 - ((pt.lat - minLat) / (maxLat - minLat));
          final px = nx * size.width;
          final py = ny * size.height;
          if (first) {
            p.moveTo(px, py);
            first = false;
          } else {
            p.lineTo(px, py);
          }
        }
        canvas.drawPath(p, roadSurfacePaint);
      }
    }

    // 6. Decorative Botanical Leaf Accents in Corners
    final leafColor = palette.isDark
        ? const Color(0xFF2E384D).withValues(alpha: 0.6)
        : (palette.mode == AppThemeMode.warmClay
            ? const Color(0xFFC7B8A5).withValues(alpha: 0.5)
            : const Color(0xFFE8C5D8).withValues(alpha: 0.6));
    _drawLeafStem(canvas, Offset(w * 0.04, h * 0.10), leafColor, 0.4);
    _drawLeafStem(canvas, Offset(w * 0.94, h * 0.90), leafColor, -2.4);

    // 7. Pulsing Radar Concentric Circles around center pin
    final pulsePaint = Paint()
      ..color = palette.primaryAccent.withValues(alpha: (0.35 - (pulseValue * 0.3)).clamp(0.0, 0.35))
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 22.0 + (pulseValue * 30.0), pulsePaint);

    final innerCirclePaint = Paint()
      ..color = palette.primaryAccent.withValues(alpha: 0.20)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 18.0, innerCirclePaint);

    // Central Heart Waypoint Pin Halo
    final haloPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 14.0, haloPaint);

    final heartPinPaint = Paint()
      ..color = palette.primaryAccent
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 10.0, heartPinPaint);
  }

  void _drawLeafStem(Canvas canvas, Offset position, Color color, double rotation) {
    canvas.save();
    canvas.translate(position.dx, position.dy);
    canvas.rotate(rotation);

    final stemPaint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final leafFill = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.fill;

    // Stem
    final stem = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(14, 10, 24, 28);
    canvas.drawPath(stem, stemPaint);

    // Leaves
    final List<Offset> leafPositions = [
      const Offset(6, 4),
      const Offset(14, 12),
      const Offset(22, 24),
    ];

    for (final lp in leafPositions) {
      final leaf = Path()
        ..moveTo(lp.dx, lp.dy)
        ..quadraticBezierTo(lp.dx + 8, lp.dy - 6, lp.dx + 12, lp.dy)
        ..quadraticBezierTo(lp.dx + 6, lp.dy + 4, lp.dx, lp.dy);
      canvas.drawPath(leaf, leafFill);
      canvas.drawPath(leaf, stemPaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ExactLocationNeighborhoodPainter oldDelegate) =>
      oldDelegate.centerLat != centerLat ||
      oldDelegate.centerLng != centerLng ||
      oldDelegate.realRoads != realRoads ||
      oldDelegate.pulseValue != pulseValue ||
      oldDelegate.palette.mode != palette.mode;
}
