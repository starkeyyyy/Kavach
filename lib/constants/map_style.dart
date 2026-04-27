// Aubergine dark theme — paste full JSON from https://mapstyle.withgoogle.com
// Store in assets/google-maps-style.json and load at runtime:

import 'package:flutter/services.dart';

Future<String> loadMapStyle() async {
  try {
    return await rootBundle.loadString('assets/google-maps-style.json');
  } catch (e) {
    return '';
  }
}
