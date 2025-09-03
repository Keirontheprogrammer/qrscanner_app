import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geolocator/geolocator.dart';

import '../data/api.dart';
import '../data/models.dart';
import 'today_screen.dart';
import '../services/geofence_watcher.dart';

class QrSignInScreen extends StatefulWidget {
  const QrSignInScreen({super.key});
  @override State<QrSignInScreen> createState() => _QrSignInScreenState();
}

class _QrSignInScreenState extends State<QrSignInScreen> {
  bool _busy = false;
  final MobileScannerController _controller = MobileScannerController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _ensurePermissions() async {
    final cam = await Permission.camera.request();
    final locWhen = await Permission.locationWhenInUse.request();
    final locAlways = await Permission.locationAlways.request(); // iOS needs both
    if (!cam.isGranted || !locWhen.isGranted) {
      throw 'Camera/Location permission is required.';
    }
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      throw 'Enable location services.';
    }
  }

  Future<void> _handleScan(String raw) async {
    if (_busy) return;
    setState(() => _busy = true);

    try {
      await _ensurePermissions();

      // Expect QR payload: { "lab_id": "<uuid>" }
      final labId = raw
          .replaceAll(' ', '')
          .replaceAll('lab_id:', '')
          .replaceAll('{', '')
          .replaceAll('}', '')
          .replaceAll('"', '')
          .split(':')
          .last; // Tiny parser for simple MVP QR text

      final blocked = await Api.isLunchBlocked(labId);
      if (blocked) {
        if (!mounted) return;
        _showSnack('Access disabled – Lunch Break');
        setState(() => _busy = false);
        return;
      }

      final lab = await Api.getLab(labId);

      // Distance guard: user must be within geofence at sign-in
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final dMeters = Geolocator.distanceBetween(pos.latitude, pos.longitude, lab.lat, lab.lng);
      if (dMeters > lab.radiusM + 25) { // small tolerance
        _showSnack('You are not within lab area (${dMeters.toStringAsFixed(0)} m away).');
        setState(() => _busy = false);
        return;
      }

      // Start session
      final sessionId = await Api.startSession(lab.id);
      _showSnack('Signed in. Tracking time…');

      // Start lightweight geofence watcher (poll-based) for MVP
      await GeofenceWatcher.instance.start(lab, sessionId);

      if (!mounted) return;
      Navigator.pushReplacementNamed(context, TodayScreen.route);
    } catch (e) {
      _showSnack(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Lab QR to Sign In')),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              final b = capture.barcodes.firstOrNull;
              final raw = b?.rawValue;
              if (raw != null) _handleScan(raw);
            },
          ),
          if (_busy) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
