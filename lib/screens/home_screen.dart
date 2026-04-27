import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:dart_geohash/dart_geohash.dart';
import '../providers/kavach_provider.dart';
import '../widgets/trust_corridor_map.dart';
import '../widgets/sos_button.dart';
import '../widgets/report_form.dart';
import '../agents/behavioral_agent.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showReport = false;
  BehavioralAgent? _agent;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Sign in anonymously
    await FirebaseAuth.instance.signInAnonymously().catchError(debugPrint);

    // Request location permission
    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever) return;

    // Watch position
    Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 50,
      ),
    ).listen((pos) async {
      final provider = context.read<KavachProvider>();
      provider.setUserLocation(pos.latitude, pos.longitude);

      final geohash = GeoHash.fromDecimalDegrees(
        pos.longitude, pos.latitude, precision: 6,
      ).hash;
      provider.setCurrentGeohash(geohash);

      // Score zone on each 50m move
      try {
        await FirebaseFunctions.instance
            .httpsCallable('score_zone')
            .call({'lat': pos.latitude, 'lng': pos.longitude});
      } catch (_) { /* silent fail if already scored */ }
    });

    // Start behavioral monitoring
    _agent = BehavioralAgent(
      context,
      onAnomaly: (score) {
        debugPrint('Behavioral anomaly detected: $score');
        // Optionally write anomaly flag to Firestore zone
      },
    );
    _agent!.start();
  }

  @override
  void dispose() {
    _agent?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const TrustCorridorMap(),

          // Top HUD
          Positioned(
            top: 56, left: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Kavach',
                      style: TextStyle(color: Color(0xFF1D9E75),
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  SizedBox(height: 2),
                  Text('Trust corridor active',
                      style: TextStyle(color: Color(0xFF888888),
                          fontSize: 11)),
                ],
              ),
            ),
          ),

          // Bottom controls
          Positioned(
            bottom: 48, left: 0, right: 0,
            child: Column(
              children: [
                GestureDetector(
                  onTap: () => setState(() => _showReport = true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E1C),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: const Color(0xFF333333)),
                    ),
                    child: const Text('Report area',
                        style: TextStyle(color: Color(0xFFCCCCCC),
                            fontSize: 14)),
                  ),
                ),
                const SOSButton(),
              ],
            ),
          ),

          // Report bottom sheet
          if (_showReport)
            Positioned(
              bottom: 0, left: 0, right: 0,
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF111111),
                  borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 8),
                    Container(width: 40, height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFF444444),
                          borderRadius: BorderRadius.circular(2))),
                    ReportForm(
                        onSubmit: () => setState(() => _showReport = false)),
                    GestureDetector(
                      onTap: () => setState(() => _showReport = false),
                      child: const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Dismiss',
                            style: TextStyle(color: Color(0xFF555555),
                                fontSize: 14)),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
