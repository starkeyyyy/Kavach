import 'package:flutter/material.dart';

class TrustColors {
  static const green = Color(0xFF1D9E75);  // trustScore >= 70
  static const amber = Color(0xFFEF9F27);  // trustScore 40-69
  static const red   = Color(0xFFE24B4A);  // trustScore < 40
  static const gray  = Color(0xFF888780);  // no data

  static Color fromScore(int? score) {
    if (score == null) return gray;
    if (score >= 70)   return green;
    if (score >= 40)   return amber;
    return red;
  }

  static String labelFromScore(int? score) {
    if (score == null) return 'gray';
    if (score >= 70)   return 'green';
    if (score >= 40)   return 'amber';
    return 'red';
  }
}
