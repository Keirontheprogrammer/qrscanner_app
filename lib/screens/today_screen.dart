import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/api.dart';

class TodayScreen extends StatefulWidget {
  static const route = '/today';
  const TodayScreen({super.key});
  @override State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  String? openSessionId;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() => loading = true);
    openSessionId = await Api.currentOpenSessionId();
    setState(() => loading = false);
  }

  Future<void> _manualSignOut() async {
    final sid = openSessionId;
    if (sid == null) return;
    await Api.stopSession(sid, method: 'manual');
    await _refresh();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Today')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: loading ? const Center(child: CircularProgressIndicator())
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Hello ${user?.email ?? 'Guest'}'),
                const SizedBox(height: 12),
                if (openSessionId != null)
                  Row(
                    children: [
                      const Icon(Icons.timer),
                      const SizedBox(width: 8),
                      const Expanded(child: Text('Session running…')),
                      FilledButton(
                        onPressed: _manualSignOut,
                        child: const Text('Sign out now'),
                      ),
                    ],
                  )
                else
                  const Text('No active session. Scan to sign in.'),
                const Spacer(),
                FilledButton.tonal(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Scan another lab QR'),
                ),
              ],
            ),
      ),
    );
  }
}
