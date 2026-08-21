import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/supabase_service.dart';

class GuardianLiveMapScreen extends StatefulWidget {
  final Map<String, dynamic> userProfile;
  final bool isSosActive;

  const GuardianLiveMapScreen({
    super.key,
    required this.userProfile,
    this.isSosActive = false,
  });

  @override
  State<GuardianLiveMapScreen> createState() => _GuardianLiveMapScreenState();
}

class _GuardianLiveMapScreenState extends State<GuardianLiveMapScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentLocation;
  DateTime? _lastUpdated;
  bool _isLoading = false;
  bool _autoRefresh = true;
  bool _locationSharingEnabled = true;
  Timer? _autoRefreshTimer;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _fetchLocation();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && _autoRefresh) {
        _fetchLocation();
      }
    });
  }

  Future<void> _fetchLocation() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      final client = SupabaseService.client;
      if (client == null) throw Exception('Supabase not connected');

      final userId = widget.userProfile['id']?.toString();
      if (userId == null || userId.isEmpty) throw Exception('No user ID');

      // Use the secure RPC that bypasses RLS but enforces guardian relationship
      final result = await client.rpc('guardian_user_location', params: {
        'target_user_id': userId,
      });

      if (result != null && result is List && result.isNotEmpty) {
        final row = result[0];
        final lat = row['last_latitude'];
        final lng = row['last_longitude'];
        final sharingEnabled = row['is_location_sharing_enabled'] ?? false;

        setState(() {
          _locationSharingEnabled = sharingEnabled;
        });

        if (lat != null && lng != null) {
          final newLoc = LatLng(
            (lat as num).toDouble(),
            (lng as num).toDouble(),
          );
          
          setState(() {
            _currentLocation = newLoc;
            if (row['last_location_update'] != null) {
              _lastUpdated = DateTime.parse(row['last_location_update']).toLocal();
            } else {
              _lastUpdated = DateTime.now();
            }
          });
          
          // Move map to new location
          if (_mapReady) {
            try {
              _mapController.move(newLoc, 16.0);
            } catch (_) {}
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching location: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getTimeAgo() {
    if (_lastUpdated == null) return 'Never';
    final diff = DateTime.now().difference(_lastUpdated!);
    if (diff.inSeconds < 10) return 'Just now';
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.userProfile['full_name'] ?? 'User Map', style: GoogleFonts.urbanist(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textDark(context))),
            if (widget.isSosActive)
              Text('ACTIVE SOS', style: GoogleFonts.urbanist(color: AppTheme.crimsonAlert, fontWeight: FontWeight.bold, fontSize: 12)),
          ],
        ),
        backgroundColor: AppTheme.bgLight(context),
        elevation: 1,
        iconTheme: IconThemeData(color: AppTheme.textDark(context)),
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation ?? const LatLng(20.5937, 78.9629),
              initialZoom: _currentLocation == null ? 4.0 : 16.0,
              onMapReady: () {
                _mapReady = true;
                if (_currentLocation != null) {
                  _mapController.move(_currentLocation!, 16.0);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.pyraksha.app',
              ),
              if (_currentLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentLocation!,
                      width: 60,
                      height: 60,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: widget.isSosActive ? AppTheme.crimsonAlert : AppTheme.neonTeal,
                              shape: BoxShape.circle,
                              boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
                            ),
                            child: const Icon(Icons.person_pin_circle_rounded, color: Colors.white, size: 30),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
          
          // Floating overlay card
          Positioned(
            bottom: 30,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.surfaceWhite(context),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: AppTheme.textDark(context).withValues(alpha: 0.12), blurRadius: 12, offset: const Offset(0, -2))],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Location sharing status warning
                  if (!_locationSharingEnabled) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.warningOrange.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppTheme.warningOrange.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_off_rounded, color: AppTheme.warningOrange, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'User has paused location sharing',
                              style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.warningOrange),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Last Updated', style: GoogleFonts.urbanist(color: AppTheme.textMuted(context), fontWeight: FontWeight.w600, fontSize: 13)),
                            const SizedBox(height: 2),
                            Text(
                              _currentLocation == null ? 'Location unavailable' : _getTimeAgo(),
                              style: GoogleFonts.urbanist(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark(context)),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isLoading ? AppTheme.textMuted(context).withValues(alpha: 0.3) : AppTheme.neonTeal,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _isLoading ? null : _fetchLocation,
                        icon: _isLoading 
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.sync_rounded, size: 20),
                        label: Text('Sync Now', style: GoogleFonts.urbanist(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(
                        _autoRefresh ? Icons.autorenew_rounded : Icons.pause_circle_outline_rounded,
                        size: 16,
                        color: _autoRefresh ? AppTheme.successGreen : AppTheme.textMuted(context),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _autoRefresh ? 'Auto-refreshing every 10s' : 'Auto-refresh paused',
                        style: GoogleFonts.urbanist(fontSize: 12, color: AppTheme.textMuted(context), fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => setState(() => _autoRefresh = !_autoRefresh),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _autoRefresh
                                ? AppTheme.successGreen.withValues(alpha: 0.12)
                                : AppTheme.textMuted(context).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _autoRefresh ? 'Pause' : 'Resume',
                            style: GoogleFonts.urbanist(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _autoRefresh ? AppTheme.successGreen : AppTheme.textMuted(context),
                            ),
                          ),
                        ),
                      ),
                    ],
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
