import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';

final supa = Supabase.instance.client;

class Api {
  static Future<Lab> getLab(String labId) async {
    final res = await supa.from('labs').select().eq('id', labId).single();
    return Lab.fromMap(res);
  }

  static Future<bool> isLunchBlocked(String labId) async {
    final res = await supa.rpc('is_lunch_blocked', params: {'lab': labId});
    return (res as bool?) ?? false;
  }

  static Future<String?> currentOpenSessionId() async {
    final uid = supa.auth.currentUser?.id;
    if (uid == null) return null;
    final rows = await supa
        .from('sessions')
        .select('id')
        .eq('user_id', uid)
        .isFilter('out_at', null)
        .order('in_at', ascending: false)
        .limit(1);
    return rows.isEmpty ? null : rows.first['id'] as String;
  }

  static Future<String> startSession(String labId) async {
    final uid = supa.auth.currentUser!.id;
    final row = await supa.from('sessions').insert({
      'user_id': uid,
      'lab_id': labId,
      'sign_in_method': 'qr',
    }).select('id').single();
    return row['id'] as String;
  }

  static Future<void> stopSession(String sessionId, {String method = 'geofence'}) async {
    await supa.from('sessions').update({
      'out_at': DateTime.now().toUtc().toIso8601String(),
      'sign_out_method': method,
    }).eq('id', sessionId);
  }
}
