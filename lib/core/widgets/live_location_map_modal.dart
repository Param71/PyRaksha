
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import '../services/emergency_dispatch_service.dart';
import '../services/theme_service.dart';

/// Interactive in-app Google Maps dialog window matching 112 India with full Theme/Dark Mode support
class LiveLocationMapModal extends StatefulWidget {
  final double initialLat;
  final double initialLng;
  final String locationName;
  final String subLocation;

  const LiveLocationMapModal({
    super.key,
    this.initialLat = 0,
    this.initialLng = 0,
    this.locationName = 'Loading location...',
    this.subLocation = '',
  });

  static Future<void> show(
    BuildContext context, {
    double initialLat = 0,
    double initialLng = 0,
    String locationName = 'Loading location...',
    String subLocation = '',
  }) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => LiveLocationMapModal(
        initialLat: initialLat,
        initialLng: initialLng,
        locationName: locationName,
        subLocation: subLocation,
      ),
    );
  }

  @override
  State<LiveLocationMapModal> createState() => _LiveLocationMapModalState();
}

class _LiveLocationMapModalState extends State<LiveLocationMapModal>
    with SingleTickerProviderStateMixin {
  late double _currentLat;
  late double _currentLng;
  late AnimationController _pulseController;
  final MapController _mapController = MapController();

  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _currentLat = widget.initialLat;
    _currentLng = widget.initialLng;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _recenterGPS() async {
    setState(() => _isLocating = true);
    HapticFeedback.mediumImpact();
    try {
      final pos = await EmergencyDispatchService.getCurrentPosition();
      if (pos != null && mounted) {
        setState(() {
          _currentLat = pos.latitude;
          _currentLng = pos.longitude;
        });
        _mapController.move(LatLng(_currentLat, _currentLng), 16.0);
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _openExternalGoogleMaps() async {
    HapticFeedback.lightImpact();
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$_currentLat,$_currentLng');
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(url);
      }
    } catch (e) {
      debugPrint('Could not launch external maps: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final double dialogWidth = (screenSize.width * 0.92).clamp(320.0, 480.0);
    final double dialogHeight = (screenSize.height * 0.82).clamp(520.0, 680.0);

    return ValueListenableBuilder<AppThemeMode>(
      valueListenable: ThemeService().themeModeNotifier,
      builder: (context, themeMode, _) {
        final palette = ThemeService.getPalette(themeMode);
        final bool isDark = palette.isDark;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              width: dialogWidth,
              height: dialogHeight,
              decoration: BoxDecoration(
                color: palette.surfaceCard,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: palette.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.6 : 0.3),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // 1. TOP HEADER (Theme adaptive)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    decoration: BoxDecoration(
                      color: palette.surfaceCard,
                      border: Border(
                        bottom: BorderSide(
                          color: isDark ? palette.primaryAccent : const Color(0xFFE53935),
                          width: 2.5,
                        ),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_rounded,
                              size: 19,
                              color: isDark ? palette.primaryAccent : const Color(0xFFE53935),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Your Current Location',
                              style: GoogleFonts.urbanist(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                color: palette.textTitle,
                                letterSpacing: -0.2,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: palette.textMuted.withValues(alpha: 0.15),
                            ),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: palette.textTitle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. INTERACTIVE GOOGLE MAPS CANVAS (PAN & ZOOMABLE)
                  Expanded(
                    child: Stack(
                      children: [
                        // Pan & Scale Gesture Map Surface
                        Positioned.fill(
                          child: ClipRect(
                            child: FlutterMap(
                              mapController: _mapController,
                              options: MapOptions(
                                initialCenter: LatLng(_currentLat, _currentLng),
                                initialZoom: 16.0,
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
                                                  color: palette.primaryAccent.withValues(alpha: (1.0 - _pulseController.value).clamp(0.0, 1.0)),
                                                ),
                                              ),
                                              Container(
                                                width: 20,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: palette.primaryAccent,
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
                            ),
                          ),
                        ),

                        // Top-Right GPS Recenter Crosshair Button
                        Positioned(
                          top: 14,
                          right: 14,
                          child: GestureDetector(
                            onTap: _recenterGPS,
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: palette.surfaceCard.withValues(alpha: 0.94),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: palette.cardBorder),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.18),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: _isLocating
                                    ? SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          valueColor: AlwaysStoppedAnimation<Color>(
                                            isDark ? palette.primaryAccent : const Color(0xFFE53935),
                                          ),
                                        ),
                                      )
                                    : Icon(
                                        Icons.my_location_rounded,
                                        size: 22,
                                        color: palette.primaryAccent,
                                      ),
                              ),
                            ),
                          ),
                        ),

                        // Bottom-Right Zoom In / Zoom Out Controls
                        Positioned(
                          bottom: 16,
                          right: 14,
                          child: Container(
                            decoration: BoxDecoration(
                              color: palette.surfaceCard.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: palette.cardBorder),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.15),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      final zoom = (_mapController.camera.zoom + 1.0).clamp(2.0, 18.0);
                                      _mapController.move(_mapController.camera.center, zoom);
                                    },
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.center,
                                    child: Icon(Icons.add, size: 22, color: palette.textTitle),
                                  ),
                                ),
                                Container(
                                  width: 32,
                                  height: 1,
                                  color: palette.cardBorder,
                                ),
                                GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      final zoom = (_mapController.camera.zoom - 1.0).clamp(2.0, 18.0);
                                      _mapController.move(_mapController.camera.center, zoom);
                                    },
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.center,
                                    child: Icon(Icons.remove, size: 22, color: palette.textTitle),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Bottom-Left Google Branding Watermark
                        Positioned(
                          bottom: 14,
                          left: 14,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: palette.surfaceCard.withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: palette.cardBorder.withValues(alpha: 0.6)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'G',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF4285F4),
                                  ),
                                ),
                                Text(
                                  'o',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFEA4335),
                                  ),
                                ),
                                Text(
                                  'o',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFFBBC05),
                                  ),
                                ),
                                Text(
                                  'g',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF4285F4),
                                  ),
                                ),
                                Text(
                                  'l',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF34A853),
                                  ),
                                ),
                                Text(
                                  'e',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFEA4335),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 3. BOTTOM LIVE ADDRESS & OPEN EXTERNAL MAPS ACTION
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.surfaceCard,
                      border: Border(
                        top: BorderSide(color: palette.cardBorder),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, -3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: (isDark ? palette.primaryAccent : const Color(0xFFE53935))
                                    .withValues(alpha: 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.place_rounded,
                                color: isDark ? palette.primaryAccent : const Color(0xFFE53935),
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.locationName,
                                    style: GoogleFonts.urbanist(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                      color: palette.textTitle,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${widget.subLocation} • ${_currentLat.toStringAsFixed(4)}°N, ${_currentLng.toStringAsFixed(4)}°E',
                                    style: GoogleFonts.urbanist(
                                      fontSize: 11,
                                      color: palette.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 42,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isDark ? palette.primaryAccent : const Color(0xFFE53935),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            onPressed: _openExternalGoogleMaps,
                            icon: const Icon(Icons.map_rounded, size: 16),
                            label: Text(
                              'Open in Google Maps App ↗',
                              style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}


