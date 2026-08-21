import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/guardian_network_service.dart';

class GuardianRequestsScreen extends StatefulWidget {
  const GuardianRequestsScreen({super.key});

  @override
  State<GuardianRequestsScreen> createState() => _GuardianRequestsScreenState();
}

class _GuardianRequestsScreenState extends State<GuardianRequestsScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _isInviting = false;

  void _sendInvite() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;

    setState(() => _isInviting = true);
    try {
      final msg = await GuardianNetworkService.inviteGuardianByEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: Colors.green));
        _emailController.clear();
      }
    } catch (e) {
      if (mounted) {
        // Strip 'Exception: ' prefix
        final errMsg = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errMsg), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isInviting = false);
    }
  }

  Widget _buildConnectionTile(Map<String, dynamic> rel, bool isGuardian) {
    final profile = rel['profile'] as Map<String, dynamic>? ?? {};
    final status = rel['status'] as String;
    final name = profile['full_name'] ?? profile['name'] ?? 'Unknown';
    final email = profile['email'] ?? '';
    final avatarUrl = profile['avatar_url'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.primaryPink(context).withOpacity(0.2),
                  backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl == null ? const Icon(Icons.person, color: Colors.white) : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: GoogleFonts.urbanist(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(email, style: GoogleFonts.urbanist(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: status == 'accepted' ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: GoogleFonts.urbanist(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: status == 'accepted' ? Colors.green : Colors.orange,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Actions
            if (isGuardian && status == 'pending') ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => GuardianNetworkService.rejectRequest(rel['id']),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => GuardianNetworkService.acceptRequest(rel['id']),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryPinkDark(context),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: const Text('Accept', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
            if (!isGuardian || status == 'accepted') ...[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => GuardianNetworkService.revokeConnection(rel['id']),
                  child: Text(
                    status == 'pending' ? 'Cancel Request' : 'Remove Connection',
                    style: GoogleFonts.urbanist(color: Colors.red, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ]
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = AuthService().currentUser.value?.accountRole ?? 'user';
    final isGuardian = role == 'guardian';

    return Scaffold(
      backgroundColor: AppTheme.bgLight(context),
      appBar: AppBar(
        title: Text(isGuardian ? 'My Protected Users' : 'My Guardians', style: GoogleFonts.urbanist(fontWeight: FontWeight.w800, color: AppTheme.textDark(context))),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: AppTheme.textDark(context)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isGuardian) ...[
              Text(
                'Invite a Guardian',
                style: GoogleFonts.urbanist(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark(context)),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  hintText: 'Enter Guardian\'s Email',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  suffixIcon: _isInviting
                      ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2))
                      : IconButton(
                          icon: const Icon(Icons.send_rounded, color: AppTheme.neonTeal),
                          onPressed: _sendInvite,
                        ),
                ),
                onSubmitted: (_) => _sendInvite(),
              ),
              const SizedBox(height: 30),
            ],
            Text(
              isGuardian ? 'Requests & Connections' : 'Your Linked Guardians',
              style: GoogleFonts.urbanist(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textDark(context)),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: GuardianNetworkService.getConnectionsStream(isGuardian: isGuardian),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error loading connections: ${snapshot.error}'));
                  }
                  final connections = snapshot.data ?? [];
                  if (connections.isEmpty) {
                    return Center(
                      child: Text('No connections yet.', style: GoogleFonts.urbanist(color: Colors.grey)),
                    );
                  }

                  return ListView.builder(
                    itemCount: connections.length,
                    itemBuilder: (context, index) {
                      return _buildConnectionTile(connections[index], isGuardian);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
