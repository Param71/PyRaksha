import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/transitions/smooth_page_route.dart';
import '../../../../core/widgets/user_avatar_view.dart';

import 'guardian_settings_screen.dart';
import 'guardian_live_map_screen.dart';
import 'package:url_launcher/url_launcher.dart';

class GuardianDashboardScreen extends StatefulWidget {
  const GuardianDashboardScreen({super.key});

  @override
  State<GuardianDashboardScreen> createState() => _GuardianDashboardScreenState();
}

class _GuardianDashboardScreenState extends State<GuardianDashboardScreen> {
  Timer? _sosPollingTimer;
  bool _isLoading = true;
  String _errorMessage = '';
  List<Map<String, dynamic>> _activeSOS = [];
  List<Map<String, dynamic>> _protectedUsers = [];
  int _pendingRequestsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadGuardianData();
  }

  @override
  void dispose() {
    _sosPollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadGuardianData() async {
    try {
      final client = SupabaseService.client;
      if (client == null) throw Exception('Supabase not initialized');

      final user = client.auth.currentUser;
      if (user == null) throw Exception('Not logged in');

      // 1. Get relationships where I am the guardian
      final rels = await client.rpc('guardian_protected_profiles');

      final List<Map<String, dynamic>> users = [];
      final List<String> userIds = [];
      for (final r in rels) {
        users.add(Map<String, dynamic>.from(r));
        userIds.add(r['id'].toString());
      }

      final pendingRels = await client
          .from('guardian_relationships')
          .select('id')
          .eq('guardian_id', user.id)
          .eq('status', 'pending');

      if (mounted) {
        setState(() {
          _protectedUsers = users;
          _pendingRequestsCount = pendingRels.length;
          _isLoading = false;
        });
      }

      // 2. Fetch Active SOS for these users
      if (userIds.isNotEmpty) {
        _listenToSOS();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (e.toString().contains('relation "public.guardian_relationships" does not exist')) {
            _errorMessage = 'Database migration pending. Please run 20260818_guardian_roles.sql in Supabase.';
          } else {
            _errorMessage = 'Failed to load connections: $e';
          }
        });
      }
    }
  }

  void _listenToSOS() {
    final client = SupabaseService.client;
    if (client == null) return;

    Future<void> fetchSOS() async {
      try {
        final data = await client
            .rpc('guardian_active_sos');
            
        if (mounted) {
          setState(() => _activeSOS = List<Map<String, dynamic>>.from(data));
        }
      } catch (e) {
        debugPrint('SOS fetch error: $e');
      }
    }

    // Initial fetch
    fetchSOS();

    // Polling fallback instead of stream due to Realtime limits
    _sosPollingTimer?.cancel();
    _sosPollingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) fetchSOS();
    });
  }

  void _openUserProfilePage(Map<String, dynamic> user) {
    Navigator.push(context, SmoothPageRoute(page: _GuardianUserProfilePage(user: user)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight(context),
      appBar: AppBar(
        title: Text('Guardian Dashboard', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(context))),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.settings_rounded, color: AppTheme.textMuted(context)),
            onPressed: () async {
              await Navigator.push(context, SmoothPageRoute(page: const GuardianSettingsScreen()));
              if (mounted) _loadGuardianData();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.neonTeal))
          : _errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(_errorMessage, textAlign: TextAlign.center, style: GoogleFonts.urbanist(color: AppTheme.crimsonAlert, fontWeight: FontWeight.bold)),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_activeSOS.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.crimsonAlert.withValues(alpha: 0.1),
                            border: Border.all(color: AppTheme.crimsonAlert),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.warning_amber_rounded, color: AppTheme.crimsonAlert, size: 32),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('ACTIVE SOS ALERT', style: GoogleFonts.urbanist(color: AppTheme.crimsonAlert, fontWeight: FontWeight.w900, fontSize: 16)),
                                    Text('${_activeSOS.length} protected user(s) in danger', style: GoogleFonts.urbanist(color: AppTheme.crimsonAlert, fontWeight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                      ],

                      if (_pendingRequestsCount > 0) ...[
                        GestureDetector(
                          onTap: () async {
                            await Navigator.push(context, SmoothPageRoute(page: const GuardianSettingsScreen()));
                            if (mounted) _loadGuardianData();
                          },
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            margin: const EdgeInsets.only(bottom: 24),
                            decoration: BoxDecoration(
                              color: AppTheme.warningOrange.withValues(alpha: 0.15),
                              border: Border.all(color: AppTheme.warningOrange),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.person_add_alt_1_rounded, color: AppTheme.warningOrange, size: 28),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Action Required', style: GoogleFonts.urbanist(color: Colors.deepOrange, fontWeight: FontWeight.w900, fontSize: 15)),
                                      Text('You have $_pendingRequestsCount pending request(s). Tap to review.', style: GoogleFonts.urbanist(color: Colors.deepOrange, fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: AppTheme.warningOrange),
                              ],
                            ),
                          ),
                        ),
                      ],

                      Text('Protected Users', style: GoogleFonts.urbanist(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark(context))),
                      const SizedBox(height: 12),
                      
                      if (_protectedUsers.isEmpty)
                        Expanded(
                          child: Center(
                            child: Text('No users have added you as a guardian yet.', style: GoogleFonts.urbanist(color: AppTheme.textMuted(context))),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.separated(
                            itemCount: _protectedUsers.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final user = _protectedUsers[index];
                              final isSosActive = _activeSOS.any((sos) => sos['user_id'] == user['id']);
                              final int battery = (user['battery_level'] as num?)?.toInt() ?? -1;
                              final String status = user['current_safety_status']?.toString() ?? 'safe';

                              return GestureDetector(
                                onTap: () => _openUserProfilePage(user),
                                child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppTheme.surfaceWhite(context),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: isSosActive ? AppTheme.crimsonAlert : AppTheme.textMuted(context).withValues(alpha: 0.2)),
                                  boxShadow: [
                                    BoxShadow(color: AppTheme.textDark(context).withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                          UserAvatarView(
                                            avatarUrl: user['avatar_url'],
                                            avatarIndex: user['avatar_index'] ?? 0,
                                            size: 40,
                                            borderColor: isSosActive ? AppTheme.crimsonAlert : AppTheme.neonTeal,
                                          ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Expanded(child: Text(user['full_name'] ?? 'Unknown User', style: GoogleFonts.urbanist(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark(context)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                                   // Battery level from backend
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: battery >= 0 && battery <= 20
                                                          ? AppTheme.crimsonAlert.withValues(alpha: 0.1)
                                                          : AppTheme.textMuted(context).withValues(alpha: 0.1),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          battery < 0
                                                              ? Icons.battery_unknown_rounded
                                                              : battery <= 20
                                                                  ? Icons.battery_alert_rounded
                                                                  : battery >= 90
                                                                      ? Icons.battery_full_rounded
                                                                      : Icons.battery_5_bar_rounded,
                                                          size: 14,
                                                          color: battery >= 0 && battery <= 20
                                                              ? AppTheme.crimsonAlert
                                                              : AppTheme.neonTeal,
                                                        ),
                                                        const SizedBox(width: 4),
                                                        Text(
                                                          battery < 0 ? '--' : '$battery%',
                                                          style: GoogleFonts.urbanist(
                                                            fontSize: 12,
                                                            fontWeight: FontWeight.bold,
                                                            color: battery >= 0 && battery <= 20
                                                                ? AppTheme.crimsonAlert
                                                                : AppTheme.textDark(context),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              // Status Indicator
                                              Row(
                                                children: [
                                                  Container(
                                                    width: 8,
                                                    height: 8,
                                                    decoration: BoxDecoration(
                                                      color: isSosActive ? AppTheme.crimsonAlert : (status == 'in_transit' ? AppTheme.warningOrange : (status == 'offline' ? AppTheme.textMuted(context) : AppTheme.neonTeal)),
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    isSosActive ? 'SOS Active 🔴' : (status == 'in_transit' ? 'In Transit 🚶' : (status == 'offline' ? 'Offline ⚫' : 'All Clear ✅')),
                                                    style: GoogleFonts.urbanist(
                                                      color: isSosActive ? AppTheme.crimsonAlert : (status == 'in_transit' ? AppTheme.warningOrange : (status == 'offline' ? AppTheme.textMuted(context) : AppTheme.neonTeal)),
                                                      fontSize: 13,
                                                      fontWeight: FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              if (user['last_location_update'] != null)
                                                Text('Updated: ${_formatTime(user['last_location_update'])}', style: GoogleFonts.urbanist(color: AppTheme.textMuted(context), fontSize: 12))
                                              else
                                                Text(user['phone_number'] ?? '', style: GoogleFonts.urbanist(color: AppTheme.textMuted(context), fontSize: 12)),
                                            ],
                                          ),
                                        ),
                                        if (isSosActive)
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.crimsonAlert, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                                            onPressed: () {
                                              Navigator.push(context, SmoothPageRoute(page: GuardianLiveMapScreen(userProfile: user, isSosActive: true)));
                                            },
                                            child: const Text('View Live', style: TextStyle(color: Colors.white)),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Divider(height: 24),
                                    // Primary Actions Row
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                      children: [
                                        _buildQuickActionButton(
                                          icon: Icons.notifications_active_rounded,
                                          label: 'Check-In',
                                          color: AppTheme.warningOrange,
                                          onTap: () async {
                                            try {
                                              await SupabaseService.client!.from('guardian_pings').insert({
                                                'guardian_id': SupabaseService.client!.auth.currentUser!.id,
                                                'target_user_id': user['id'],
                                              });
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                                  content: Text('Check-In ping sent to ${user['full_name'] ?? 'user'}'),
                                                  backgroundColor: AppTheme.warningOrange,
                                                  behavior: SnackBarBehavior.floating,
                                                ));
                                              }
                                            } catch (e) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                                  content: Text('Failed to send ping: $e'),
                                                  backgroundColor: AppTheme.crimsonAlert,
                                                  behavior: SnackBarBehavior.floating,
                                                ));
                                              }
                                            }
                                          },
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons.phone_rounded,
                                          label: 'Call',
                                          color: AppTheme.primaryPink(context),
                                          onTap: () async {
                                            if (user['phone_number'] != null) {
                                              final Uri url = Uri.parse('tel:${user['phone_number']}');
                                              if (await canLaunchUrl(url)) {
                                                await launchUrl(url);
                                              }
                                            }
                                          },
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons.map_rounded,
                                          label: 'Live Map',
                                          color: AppTheme.neonTeal,
                                          onTap: () {
                                            Navigator.push(context, SmoothPageRoute(page: GuardianLiveMapScreen(userProfile: user, isSosActive: isSosActive)));
                                          },
                                        ),
                                        _buildQuickActionButton(
                                          icon: Icons.person_rounded,
                                          label: 'Profile',
                                          color: AppTheme.textMuted(context),
                                          onTap: () => _openUserProfilePage(user),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    // Emergency Quick-Dial Row
                                    Row(
                                      children: [
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppTheme.textDark(context),
                                              side: BorderSide(color: AppTheme.textMuted(context).withValues(alpha: 0.2)),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              padding: const EdgeInsets.symmetric(vertical: 8),
                                            ),
                                            icon: const Icon(Icons.local_police_rounded, size: 18, color: Colors.blueAccent),
                                            label: Text('Police (100)', style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.bold)),
                                            onPressed: () async {
                                              final Uri url = Uri.parse('tel:100');
                                              if (await canLaunchUrl(url)) await launchUrl(url);
                                            },
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppTheme.textDark(context),
                                              side: BorderSide(color: AppTheme.textMuted(context).withValues(alpha: 0.2)),
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              padding: const EdgeInsets.symmetric(vertical: 8),
                                            ),
                                            icon: const Icon(Icons.medical_services_rounded, size: 18, color: AppTheme.crimsonAlert),
                                            label: Text('Helpline (181)', style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.bold)),
                                            onPressed: () async {
                                              final Uri url = Uri.parse('tel:181');
                                              if (await canLaunchUrl(url)) await launchUrl(url);
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

  String _formatTime(String isoString) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Unknown';
    }
  }

  Widget _buildQuickActionButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.urbanist(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}


/// Full-page profile view for a protected user — replaces the bottom sheet
class _GuardianUserProfilePage extends StatelessWidget {
  final Map<String, dynamic> user;

  const _GuardianUserProfilePage({required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgLight(context),
      appBar: AppBar(
        title: Text(user['full_name'] ?? 'User Profile', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(context))),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: AppTheme.textDark(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar + Name header
            Center(
              child: Column(
                children: [
                  UserAvatarView(
                    avatarUrl: user['avatar_url'],
                    avatarIndex: user['avatar_index'] ?? 0,
                    size: 100,
                    borderColor: AppTheme.primaryPink(context),
                  ),
                  const SizedBox(height: 16),
                  Text(user['full_name'] ?? 'Unknown User', style: GoogleFonts.urbanist(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.textDark(context))),
                  const SizedBox(height: 4),
                  if (user['username'] != null && user['username'].toString().isNotEmpty)
                    Text('@${user['username']}', style: GoogleFonts.urbanist(fontSize: 15, color: AppTheme.textMuted(context), fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(user['phone_number'] ?? 'No phone number', style: GoogleFonts.urbanist(fontSize: 15, color: AppTheme.textMuted(context))),
                  if (user['email'] != null && user['email'].toString().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(user['email'], style: GoogleFonts.urbanist(fontSize: 14, color: AppTheme.textMuted(context))),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Bio
            if (user['bio'] != null && user['bio'].toString().isNotEmpty) ...[
              _buildSectionCard(context, 'Bio', [
                Text(user['bio'], style: GoogleFonts.urbanist(fontSize: 15, color: AppTheme.textLight(context), height: 1.5)),
              ]),
              const SizedBox(height: 16),
            ],

            // Personal Info
            _buildSectionCard(context, 'Personal Information', [
              _buildInfoRow(context, Icons.cake_rounded, 'Age', user['age']?.toString() ?? 'Not specified'),
              _buildInfoRow(context, Icons.calendar_today_rounded, 'Date of Birth', user['date_of_birth'] ?? 'Not specified'),
              _buildInfoRow(context, Icons.work_rounded, 'Occupation', user['occupation_type'] ?? 'Not specified'),
              if (user['organization'] != null && user['organization'].toString().isNotEmpty)
                _buildInfoRow(context, Icons.business_rounded, 'Organization', user['organization']),
              if (user['role_or_degree'] != null && user['role_or_degree'].toString().isNotEmpty)
                _buildInfoRow(context, Icons.school_rounded, 'Role/Degree', user['role_or_degree']),
            ]),

            const SizedBox(height: 16),

            // Medical & Physical
            _buildSectionCard(context, 'Medical & Physical Information', [
              _buildInfoRow(context, Icons.bloodtype_rounded, 'Blood Group', user['emergency_blood_group'] ?? 'Not specified'),
              _buildInfoRow(context, Icons.height_rounded, 'Height', user['height'] != null && user['height'].toString().isNotEmpty ? user['height'] : 'Not specified'),
              if (user['medical_notes'] != null && user['medical_notes'].toString().isNotEmpty)
                _buildInfoRow(context, Icons.medical_information_rounded, 'Medical Notes', user['medical_notes']),
            ]),

            const SizedBox(height: 16),

            // Emergency Notes
            if (user['responder_notes'] != null && user['responder_notes'].toString().isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.crimsonAlert.withValues(alpha: 0.08),
                  border: Border.all(color: AppTheme.crimsonAlert.withValues(alpha: 0.4)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.warning_rounded, color: AppTheme.crimsonAlert, size: 20),
                        const SizedBox(width: 8),
                        Text('Emergency Notes', style: GoogleFonts.urbanist(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.crimsonAlert)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(user['responder_notes'], style: GoogleFonts.urbanist(fontSize: 15, color: AppTheme.crimsonAlert, fontWeight: FontWeight.w600, height: 1.5)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Home address
            if (user['home_address'] != null && user['home_address'].toString().isNotEmpty) ...[
              _buildSectionCard(context, 'Home Address', [
                _buildInfoRow(context, Icons.home_rounded, 'Address', user['home_address']),
              ]),
              const SizedBox(height: 16),
            ],

            // Location Status
            _buildSectionCard(context, 'Location Sharing', [
              _buildInfoRow(
                context,
                user['is_location_sharing_enabled'] == true ? Icons.location_on_rounded : Icons.location_off_rounded,
                'Status',
                user['is_location_sharing_enabled'] == true ? 'Enabled' : 'Disabled',
              ),
              if (user['last_location_update'] != null)
                _buildInfoRow(context, Icons.access_time_rounded, 'Last Update', _formatTimeAgo(user['last_location_update'])),
            ]),
            
            const SizedBox(height: 16),

            // Geofence Alerts (Mocked)
            _buildSectionCard(context, 'Geofence Safe Zones', [
              _buildInfoRow(context, Icons.home_work_rounded, 'Home Zone', '500m radius (Active)'),
              _buildInfoRow(context, Icons.school_rounded, 'College Zone', '1km radius (Active)'),
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Geofence configuration coming soon!'),
                      backgroundColor: AppTheme.neonTeal,
                      behavior: SnackBarBehavior.floating,
                    ));
                  },
                  icon: const Icon(Icons.add_location_alt_rounded, color: AppTheme.neonTeal, size: 18),
                  label: Text('Add Safe Zone', style: GoogleFonts.urbanist(fontWeight: FontWeight.bold, color: AppTheme.neonTeal)),
                ),
              ),
            ]),

            const SizedBox(height: 16),

            // SOS History Log (Mocked)
            _buildSectionCard(context, 'SOS History Log', [
              _buildHistoryItem(context, 'Aug 18, 2026 • 10:45 PM', 'Resolved (False Alarm)', 'Triggered via Power Button Tap'),
              const Divider(height: 24),
              _buildHistoryItem(context, 'Jul 04, 2026 • 02:15 PM', 'Escalated to Police', 'Triggered via Voice Keyword'),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () {},
                  child: Text('View Full Timeline', style: GoogleFonts.urbanist(fontWeight: FontWeight.bold, color: AppTheme.textMuted(context))),
                ),
              ),
            ]),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard(BuildContext context, String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.textMuted(context).withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.urbanist(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.textDark(context))),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppTheme.primaryPink(context), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.urbanist(fontSize: 14, color: AppTheme.textDark(context)),
                children: [
                  TextSpan(text: '$label: ', style: const TextStyle(fontWeight: FontWeight.w700)),
                  TextSpan(text: value, style: TextStyle(fontWeight: FontWeight.w500, color: AppTheme.textLight(context))),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimeAgo(String isoString) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Unknown';
    }
  }

  Widget _buildHistoryItem(BuildContext context, String date, String status, String method) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(date, style: GoogleFonts.urbanist(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textDark(context))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: status.contains('Resolved') ? AppTheme.neonTeal.withValues(alpha: 0.1) : AppTheme.crimsonAlert.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                status,
                style: GoogleFonts.urbanist(fontSize: 11, fontWeight: FontWeight.bold, color: status.contains('Resolved') ? AppTheme.neonTeal : AppTheme.crimsonAlert),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(method, style: GoogleFonts.urbanist(fontSize: 13, color: AppTheme.textMuted(context))),
      ],
    );
  }
}
