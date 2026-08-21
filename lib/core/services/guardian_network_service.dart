import 'package:flutter/foundation.dart';
import 'supabase_service.dart';

class GuardianNetworkService {
  /// Invites a Guardian by their email address.
  /// Returns a success message or throws an error.
  static Future<String> inviteGuardianByEmail(String email) async {
    final sb = SupabaseService.client;
    if (sb == null) throw Exception('No network connection.');

    if (sb.auth.currentUser == null) throw Exception('You must be logged in to send invites.');

    final targetEmail = email.trim().toLowerCase();
    
    await sb.rpc('invite_guardian_by_email', params: {'target_email': targetEmail});
    // Deliberately generic: account existence must not be enumerable.
    return 'If that email belongs to a PyRaksha account, an invitation was sent.';
  }

  /// Returns a stream of Guardian Relationships (Joined with profiles)
  static Stream<List<Map<String, dynamic>>> getConnectionsStream({required bool isGuardian}) async* {
    final client = SupabaseService.client;
    if (client == null) throw Exception('Supabase not connected');
    
    if (client.auth.currentUser == null) throw Exception('Not logged in');
    final expandColumn = isGuardian ? 'user_id' : 'guardian_id';

    // Fallback to polling instead of realtime to avoid RealtimeSubscribeException 
    // if the table isn't added to the publication in Supabase settings.
    while (true) {
      try {
        final data = await client.rpc('guardian_connections');
        
        final enriched = (data as List<dynamic>).map<Map<String, dynamic>>((r) {
           final row = r as Map<String, dynamic>;
           return {
             'id': row['id'],
             'status': row['status'],
             expandColumn: row['counterpart_id'],
             'profile': {
               'id': row['counterpart_id'],
               'full_name': row['full_name'],
               'email': row['email'],
               'avatar_url': row['avatar_url'],
               'phone_number': row['phone_number'],
             },
           };
        }).toList();

        yield enriched;
      } catch (e) {
        // Yield error but keep polling
        debugPrint('Polling error: $e');
        yield* Stream.error(e);
      }
      await Future.delayed(const Duration(seconds: 3));
    }
  }

  static Future<void> acceptRequest(String relationId) async {
    final sb = SupabaseService.client;
    if (sb == null) return;
    await sb.rpc('respond_to_guardian_invite', params: {'relation_id': relationId, 'accept_invite': true});
  }

  static Future<void> rejectRequest(String relationId) async {
    final sb = SupabaseService.client;
    if (sb == null) return;
    await sb.rpc('respond_to_guardian_invite', params: {'relation_id': relationId, 'accept_invite': false});
  }

  static Future<void> revokeConnection(String relationId) async {
    final sb = SupabaseService.client;
    if (sb == null) return;
    await sb.rpc('revoke_guardian_connection', params: {'relation_id': relationId});
  }
}
