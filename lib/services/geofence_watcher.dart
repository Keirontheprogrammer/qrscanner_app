import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../data/models.dart';
import '../data/api.dart';

class GeofenceWatcher {
  GeofenceWatcher._();
  static final GeofenceWatcher instance = GeofenceWatcher._();

  Timer? _timer;
  DateTime? _firstOutside;
  String? _sessionId;
  Lab? _lab;

  Future<void> start(Lab lab, String sessionId) async {
    await Geolocator.requestPermission();
    _lab = lab;
    _sessionId = sessionId;
    _firstOutside = null;

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) async {
      try {
        final pos = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        final d = Geolocator.distanceBetween(
            pos.latitude, pos.longitude, lab.lat, lab.lng);

        final outside = d > lab.radiusM + 25;
        if (!outside) {
          _firstOutside = null; // back inside -> reset
          return;
        }

        _firstOutside ??= DateTime.now();
        final outsideFor = DateTime.now().difference(_firstOutside!).inSeconds;
        if (outsideFor >= 60 && _sessionId != null) {
          final sid = _sessionId!;
          _sessionId = null; // prevent double calls
          await Api.stopSession(sid, method: 'geo_leave_60s');
          _timer?.cancel();
        }
      } catch (_) {}
    });
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _firstOutside = null;
    _lab = null;
    _sessionId = null;
  }
}
