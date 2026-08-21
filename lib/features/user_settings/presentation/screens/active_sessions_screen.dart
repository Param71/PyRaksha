import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/theme_service.dart';

class ActiveSessionsScreen extends StatefulWidget {
  const ActiveSessionsScreen({super.key});

  @override
  State<ActiveSessionsScreen> createState() => _ActiveSessionsScreenState();
}

class _ActiveSessionsScreenState extends State<ActiveSessionsScreen> {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  List<Map<String, dynamic>> _sessions = [];

  @override
  void initState() {
    super.initState();
    _fetchSessions();
  }

  Future<void> _fetchSessions() async {
    setState(() => _isLoading = true);
    try {
      final user = AuthService().currentUser.value;
      if (user != null) {
        final data = await _supabase
            .from('user_sessions')
            .select('*')
            .eq('user_id', user.id)
            .eq('is_active', true)
            .order('last_active', ascending: false);
        setState(() {
          _sessions = List<Map<String, dynamic>>.from(data);
        });
      }
    } catch (e) {
      debugPrint('Error fetching active sessions: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _revokeSession(String sessionId) async {
    try {
      await _supabase
          .from('user_sessions')
          .update({'is_active': false})
          .eq('id', sessionId);
      _fetchSessions();
    } catch (e) {
      debugPrint('Error revoking session: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = ThemeService().palette;

    return Scaffold(
      backgroundColor: palette.bgPrimary,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: palette.textTitle),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Where I'm logged in",
          style: GoogleFonts.urbanist(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: palette.textTitle,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _sessions.isEmpty
              ? Center(
                  child: Text(
                    "No active sessions found.",
                    style: GoogleFonts.urbanist(color: palette.textMuted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _sessions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final session = _sessions[index];
                    final String deviceName = session['device_name'] ?? 'Unknown Device';
                    final String os = session['device_os'] ?? 'Unknown OS';
                    final String ip = session['ip_address'] ?? 'Unknown IP';
                    
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.surfaceCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: palette.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: palette.primaryAccent.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.devices_rounded,
                              color: palette.primaryAccent,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  deviceName,
                                  style: GoogleFonts.urbanist(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: palette.textTitle,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$os • IP: $ip',
                                  style: GoogleFonts.urbanist(
                                    fontSize: 13,
                                    color: palette.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.logout_rounded, color: AppTheme.crimsonAlert),
                            onPressed: () => _revokeSession(session['id']),
                            tooltip: 'Log out device',
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
