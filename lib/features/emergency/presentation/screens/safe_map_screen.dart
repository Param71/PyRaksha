import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geolocator_android/geolocator_android.dart';
import 'package:http/http.dart' as http;
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/pyraksha_logo.dart';
import '../../../../core/models/safe_haven.dart';


class SafeMapScreen extends StatefulWidget {
  const SafeMapScreen({super.key});

  @override
  State<SafeMapScreen> createState() => _SafeMapScreenState();
}

class _SafeMapScreenState extends State<SafeMapScreen> {
  String _selectedCategory = 'all';
  double _userLat = 0;
  double _userLng = 0;
  bool _isLoading = true;
  String _errorMessage = '';

  List<SafeHaven> _nearbyHavens = [];
  StreamSubscription<Position>? _positionStreamSub;

  // Overpass API mirrors — tried in order if one fails
  static const List<String> _overpassMirrors = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.kumi.systems/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
  ];

  @override
  void initState() {
    super.initState();
    _loadUserLocationAndHavens();
  }

  @override
  void dispose() {
    _positionStreamSub?.cancel();
    super.dispose();
  }

  Future<void> _loadUserLocationAndHavens() async {
    if (mounted) setState(() { _isLoading = true; _errorMessage = ''; });

    // ── Step 1: Get location permission directly (fast path on Android) ──
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() { _isLoading = false; _errorMessage = 'Location services are turned off. Please enable GPS and try again.'; });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (mounted) setState(() { _isLoading = false; _errorMessage = 'Location permission denied. Please allow location access in App Settings.'; });
        return;
      }

      // Use Google Play Services FLP (fastest first fix on Android, do NOT forceAndroidLocationManager)
      Position? pos;
      try {
        pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 20),
        );
      } catch (_) {
        // If fresh fix times out, use last known
        pos = await Geolocator.getLastKnownPosition();
      }

      if (pos != null) {
        _userLat = pos.latitude;
        _userLng = pos.longitude;
      } else {
        if (mounted) setState(() { _isLoading = false; _errorMessage = 'Could not get your GPS location. Please turn on Location/GPS and try again.'; });
        return;
      }
    } catch (e) {
      if (mounted) setState(() { _isLoading = false; _errorMessage = 'Location error: $e'; });
      return;
    }

    // ── Step 2: Fetch nearby havens from Overpass ──
    await _generateAndFetchNearbyHavens();

    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _generateAndFetchNearbyHavens() async {
    final List<SafeHaven> fetchedHavens = [];
    String? lastError;

    const radiusMeters = 5000.0; // expanded to 5km for better results
    final query = '''
      [out:json][timeout:25];
      (
        node["amenity"="police"](around:$radiusMeters,$_userLat,$_userLng);
        way["amenity"="police"](around:$radiusMeters,$_userLat,$_userLng);
        node["amenity"="hospital"](around:$radiusMeters,$_userLat,$_userLng);
        way["amenity"="hospital"](around:$radiusMeters,$_userLat,$_userLng);
        node["social_facility"="shelter"](around:$radiusMeters,$_userLat,$_userLng);
        way["social_facility"="shelter"](around:$radiusMeters,$_userLat,$_userLng);
        node["amenity"="pharmacy"](around:$radiusMeters,$_userLat,$_userLng);
        way["amenity"="pharmacy"](around:$radiusMeters,$_userLat,$_userLng);
        node["amenity"="clinic"](around:$radiusMeters,$_userLat,$_userLng);
        way["amenity"="clinic"](around:$radiusMeters,$_userLat,$_userLng);
      );
      out center;
    ''';

    // Try each Overpass mirror in sequence until one succeeds
    for (final mirror in _overpassMirrors) {
      try {
        debugPrint('[SafeMap] Trying Overpass mirror: $mirror at $_userLat, $_userLng');
        final res = await http.post(
          Uri.parse(mirror),
          body: {'data': query},
        ).timeout(const Duration(seconds: 30));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final elements = data['elements'] as List<dynamic>? ?? [];
          debugPrint('[SafeMap] Overpass returned ${elements.length} elements from $mirror');

          for (final el in elements) {
            final tags = el['tags'] as Map<String, dynamic>? ?? {};
            final name = tags['name'] as String? ?? '';
            final amenity = tags['amenity'] as String? ?? tags['social_facility'] as String? ?? '';

            double lat = (el['lat'] as num?)?.toDouble() ?? (el['center']?['lat'] as num?)?.toDouble() ?? 0.0;
            double lon = (el['lon'] as num?)?.toDouble() ?? (el['center']?['lon'] as num?)?.toDouble() ?? 0.0;

            if (lat == 0.0 || lon == 0.0) continue;

            String cat = 'police_station';
            String displayName = name;

            if (amenity == 'hospital' || amenity == 'clinic') {
              cat = 'hospital_24x7';
              if (displayName.isEmpty) displayName = amenity == 'clinic' ? 'Clinic' : 'Hospital';
            } else if (amenity == 'pharmacy') {
              cat = 'pharmacy_24x7';
              if (displayName.isEmpty) displayName = 'Pharmacy';
            } else if (amenity == 'shelter' || tags['social_facility'] == 'shelter') {
              cat = 'shelter';
              if (displayName.isEmpty) displayName = 'Shelter';
            } else {
              if (displayName.isEmpty) displayName = 'Police Station';
            }

            final double dist = Geolocator.distanceBetween(_userLat, _userLng, lat, lon);

            fetchedHavens.add(SafeHaven(
              id: 'osm_${el['id']}',
              name: displayName,
              category: cat,
              latitude: lat,
              longitude: lon,
              address: tags['addr:street'] ?? tags['addr:locality'] ?? tags['addr:city'] ?? 'Near your location',
              contactPhone: tags['phone'] ?? tags['contact:phone'] ?? '112',
              open24x7: true,
              distanceMeters: dist,
            ));
          }
          // Success — break out of mirror retry loop
          lastError = null;
          break;
        } else {
          lastError = 'Server error ${res.statusCode} from $mirror';
          debugPrint('[SafeMap] $lastError');
        }
      } catch (e) {
        lastError = e.toString();
        debugPrint('[SafeMap] Mirror $mirror failed: $e — trying next...');
        continue;
      }
    }

    fetchedHavens.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    _nearbyHavens = fetchedHavens;

    if (fetchedHavens.isEmpty && lastError != null && mounted) {
      setState(() => _errorMessage = 'Could not reach map service. Check your internet and try again.');
    }
  }

  List<SafeHaven> get _filteredHavens {
    if (_selectedCategory == 'all') return _nearbyHavens;
    if (_selectedCategory == 'police_station') {
      return _nearbyHavens
          .where((h) => h.category == 'police_station' || h.category == 'pink_booth')
          .toList();
    }
    return _nearbyHavens.where((h) => h.category == _selectedCategory).toList();
  }

  void _openDirections(SafeHaven haven) async {
    final mapsUrl = Uri.parse(
        'https://www.google.com/maps/dir/?api=1&destination=${haven.latitude},${haven.longitude}');
    if (await canLaunchUrl(mapsUrl)) {
      await launchUrl(mapsUrl, mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(mapsUrl);
    }
  }

  void _callHaven(String phone) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final telUri = Uri.parse('tel:$cleanPhone');
    if (await canLaunchUrl(telUri)) {
      await launchUrl(telUri);
    }
  }

  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.toInt()}m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight(context),
      appBar: AppBar(
        backgroundColor: AppTheme.bgLight(context),
        elevation: 0,
        title: Text(
          'Nearby Safe Places',
          style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(context)),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textDark(context)),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.my_location_rounded, color: AppTheme.primaryPink(context)),
            tooltip: 'Refresh Nearby Safe Places',
            onPressed: _loadUserLocationAndHavens,
          ),
        ],
      ),
      body: _isLoading
          ? const _PyRakshaHavenLoader()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      _CategoryChip(
                        label: 'All Safe Places',
                        isSelected: _selectedCategory == 'all',
                        onSelected: () => setState(() => _selectedCategory == 'all' ? null : _selectedCategory = 'all'),
                      ),
                      _CategoryChip(
                        label: 'Police & Shelters',
                        isSelected: _selectedCategory == 'police_station',
                        onSelected: () => setState(() => _selectedCategory = 'police_station'),
                      ),
                      _CategoryChip(
                        label: '24x7 Hospitals',
                        isSelected: _selectedCategory == 'hospital_24x7',
                        onSelected: () => setState(() => _selectedCategory = 'hospital_24x7'),
                      ),
                      _CategoryChip(
                        label: '24x7 Pharmacies',
                        isSelected: _selectedCategory == 'pharmacy_24x7',
                        onSelected: () => setState(() => _selectedCategory = 'pharmacy_24x7'),
                      ),
                    ],
                  ),
                ),

                // Location Subheader
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_filteredHavens.length} Verified Safe Places near you',
                        style: GoogleFonts.urbanist(
                          color: AppTheme.textDark(context),
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryPink(context).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.near_me_rounded, size: 11, color: AppTheme.primaryPink(context)),
                            const SizedBox(width: 4),
                            Text(
                              'Live GPS Active',
                              style: GoogleFonts.urbanist(
                                color: AppTheme.primaryPink(context),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Safe Havens List or Empty/Error State
                Expanded(
                  child: _errorMessage.isNotEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.location_off_rounded, size: 54, color: AppTheme.crimsonAlert.withValues(alpha: 0.8)),
                                const SizedBox(height: 16),
                                Text(
                                  _errorMessage,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.urbanist(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textDark(context),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                ElevatedButton.icon(
                                  onPressed: _loadUserLocationAndHavens,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Retry Scan'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primaryPink(context),
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _filteredHavens.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.shield_outlined, size: 54, color: AppTheme.textMuted(context)),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No verified safe spaces found within 5km of your location.',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.urbanist(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textDark(context),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    OutlinedButton.icon(
                                      onPressed: _loadUserLocationAndHavens,
                                      icon: const Icon(Icons.refresh_rounded),
                                      label: const Text('Refresh Scan'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppTheme.primaryPink(context),
                                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              itemCount: _filteredHavens.length,
                              separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                              itemBuilder: (ctx, index) {
                                final haven = _filteredHavens[index];
                                return _SafeHavenCard(
                                  haven: haven,
                                  formattedDistance: _formatDistance(haven.distanceMeters),
                                  onNavigate: () => _openDirections(haven),
                                  onCall: () => _callHaven(haven.contactPhone),
                                );
                              },
                            ),
                ),
              ],
            ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onSelected,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryPink(context) : AppTheme.surfaceWhite(context),
            borderRadius: BorderRadius.circular(50),
            boxShadow: [isSelected ? AppTheme.shadowPink(context) : AppTheme.shadowSoft(context)],
          ),
          child: Text(
            label,
            style: GoogleFonts.urbanist(
              color: isSelected ? Colors.white : AppTheme.textDark(context),
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _SafeHavenCard extends StatelessWidget {
  final SafeHaven haven;
  final String formattedDistance;
  final VoidCallback onNavigate;
  final VoidCallback onCall;

  const _SafeHavenCard({
    required this.haven,
    required this.formattedDistance,
    required this.onNavigate,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    IconData iconData = Icons.shield;
    Color iconColor = AppTheme.neonTeal;

    if (haven.category.contains('pink') || haven.category.contains('police')) {
      iconData = haven.category.contains('pink') ? Icons.badge : Icons.local_police;
      iconColor = AppTheme.primaryPink(context);
    } else if (haven.category.contains('hospital')) {
      iconData = Icons.local_hospital;
      iconColor = AppTheme.crimsonAlert;
    } else if (haven.category.contains('pharmacy')) {
      iconData = Icons.medication;
      iconColor = AppTheme.warningOrange;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite(context),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [AppTheme.shadowSoft(context)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(iconData, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      haven.name,
                      style: GoogleFonts.urbanist(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: AppTheme.textDark(context),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      haven.address,
                      style: GoogleFonts.urbanist(
                        fontSize: 11.5,
                        color: AppTheme.textMuted(context),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.bgLight(context),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  formattedDistance,
                  style: GoogleFonts.urbanist(
                    color: AppTheme.primaryPink(context),
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textDark(context),
                    side: BorderSide(color: AppTheme.primaryPink(context).withValues(alpha: 0.3)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  icon: const Icon(Icons.directions, size: 15, color: AppTheme.neonTeal),
                  label: Text('Directions', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12)),
                  onPressed: onNavigate,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryPink(context),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(50)),
                  ),
                  icon: const Icon(Icons.phone, size: 15),
                  label: Text('Call Haven', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 12)),
                  onPressed: onCall,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PyRakshaHavenLoader extends StatefulWidget {
  const _PyRakshaHavenLoader();

  @override
  State<_PyRakshaHavenLoader> createState() => _PyRakshaHavenLoaderState();
}

class _PyRakshaHavenLoaderState extends State<_PyRakshaHavenLoader>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              final scale = 1.0 + (_animController.value * 0.12);
              final rippleScale = 1.0 + (_animController.value * 0.45);
              final rippleAlpha = (1.0 - _animController.value).clamp(0.0, 1.0);

              return Stack(
                alignment: Alignment.center,
                children: [
                  // Outer Pulsing Glow Ripple
                  Transform.scale(
                    scale: rippleScale,
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppTheme.primaryPink(context).withValues(alpha: rippleAlpha * 0.45),
                          width: 2.5,
                        ),
                      ),
                    ),
                  ),

                  // Middle Soft Halo
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.primaryPink(context).withValues(alpha: 0.08),
                    ),
                  ),

                  // Brand PyRaksha Logo Badge
                  Transform.scale(
                    scale: scale,
                    child: Container(
                      width: 64,
                      height: 64,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppTheme.primaryGradient(context),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x55EE2A7B),
                            blurRadius: 18,
                            spreadRadius: 2,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const PyRakshaLogo(size: 36, color: Colors.white),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Finding verified 24/7 Havens...',
            style: GoogleFonts.urbanist(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: AppTheme.textDark(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Scanning Police, Pink Booths & 24x7 Hospitals',
            style: GoogleFonts.urbanist(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMuted(context),
            ),
          ),
        ],
      ),
    );
  }
}
