import 'dart:async';
import 'dart:math';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import '../providers/kavach_provider.dart';

class BehavioralAgent {
  static const _windowSize = 15;
  static const _anomalyThresholdVariance = 6.0;

  final List<double> _readings = [];
  StreamSubscription<AccelerometerEvent>? _subscription;
  final BuildContext _context;
  final void Function(double score) onAnomaly;

  BehavioralAgent(this._context, {required this.onAnomaly});

  void start() {
    _subscription = accelerometerEventStream(
      samplingPeriod: const Duration(milliseconds: 200),
    ).listen((event) {
      final magnitude = sqrt(
        event.x * event.x + event.y * event.y + event.z * event.z,
      );

      _readings.add(magnitude);
      if (_readings.length > _windowSize) _readings.removeAt(0);
      if (_readings.length < _windowSize) return;

      final avg = _readings.reduce((a, b) => a + b) / _readings.length;
      final variance = _readings
              .map((v) => pow(v - avg, 2))
              .reduce((a, b) => a + b) /
          _readings.length;

      // Low variance = calm = safe (high score)
      // High variance = sudden movement = anomaly (low score)
      final behaviorScore = (100 - variance * 12).clamp(0, 100).toDouble();

      _context.read<KavachProvider>().setBehaviorScore(behaviorScore);

      if (variance > _anomalyThresholdVariance) {
        onAnomaly(behaviorScore);
      }
    });
  }

  void stop() {
    _subscription?.cancel();
    _subscription = null;
    _readings.clear();
  }

  /// For demo: manually inject an anomaly to show judges
  void simulateAnomaly() {
    _context.read<KavachProvider>().setBehaviorScore(18);
    onAnomaly(18);
  }
}
