import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:provider/provider.dart';
import 'package:dart_geohash/dart_geohash.dart';
import '../providers/kavach_provider.dart';
import '../constants/colors.dart';

class SOSButton extends StatefulWidget {
  const SOSButton({super.key});

  @override
  State<SOSButton> createState() => _SOSButtonState();
}

class _SOSButtonState extends State<SOSButton> {
  bool _holding = false;
  double _progress = 0;
  Timer? _timer;

  void _startHold() {
    setState(() { _holding = true; _progress = 0; });
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      setState(() { _progress += 100 / 30; });
      if (_progress >= 100) _triggerSOS();
    });
  }

  void _cancelHold() {
    _timer?.cancel();
    setState(() { _holding = false; _progress = 0; });
  }

  Future<void> _triggerSOS() async {
    _cancelHold();
    final provider = context.read<KavachProvider>();
    provider.setSosActive(true);

    final user = FirebaseAuth.instance.currentUser;
    final loc = provider.userLocation;
    if (user == null || loc == null) return;

    final geohash = GeoHash.fromDecimalDegrees(
      loc.lng, loc.lat, precision: 6,
    ).hash;
    final timestamp = DateTime.now().toUtc().toIso8601String();

    try {
      // 1. Create evidence packet
      final evidenceResult = await FirebaseFunctions.instance
          .httpsCallable('create_evidence_packet')
          .call({
        'userId': user.uid,
        'eventType': 'SOS',
        'lat': loc.lat,
        'lng': loc.lng,
        'geohash': geohash,
      });

      final evidenceHash = evidenceResult.data['evidenceHash'];

      // 2. Write SOS event (triggers sos_handler Cloud Function)
      await FirebaseFirestore.instance.collection('sos_events').add({
        'userId': user.uid,
        'lat': loc.lat,
        'lng': loc.lng,
        'geohash': geohash,
        'timestamp': timestamp,
        'evidenceHash': evidenceHash,
        'status': 'pending',
      });

      if (mounted) {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: const Color(0xFF1A1A18),
            title: const Text('SOS Activated',
                style: TextStyle(color: Colors.white)),
            content: const Text(
                'Emergency evidence secured. Community angels notified.',
                style: TextStyle(color: Color(0xFF888780))),
            actions: [
              TextButton(
                onPressed: () {
                  provider.setSosActive(false);
                  Navigator.pop(context);
                },
                child: const Text('I am safe now',
                    style: TextStyle(color: Color(0xFF1D9E75))),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      debugPrint('SOS error: $e');
      provider.setSosActive(false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('SOS failed. Please call 112.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _holding
              ? 'Hold... ${_progress.round()}%'
              : 'Hold 3s for SOS',
          style: const TextStyle(color: Color(0xFFAAAAAA), fontSize: 13),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onLongPressStart: (_) => _startHold(),
          onLongPressEnd: (_) => _cancelHold(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 96, height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _holding
                  ? const Color(0xFF4A1B0C)
                  : const Color(0xFF2C2C2A),
              border: Border.all(
                color: _holding ? TrustColors.red : const Color(0xFF888888),
                width: 3,
              ),
            ),
            child: const Center(
              child: Text('SOS',
                  style: TextStyle(color: Colors.white,
                      fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ],
    );
  }
}
