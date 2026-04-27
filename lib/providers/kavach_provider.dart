import 'package:flutter/foundation.dart';

class Zone {
  final String id;
  final int envScore;
  final int communityScore;
  final bool behaviorFlag;
  final int trustScore;
  final String color;
  final DateTime? lastUpdated;
  final int reportCount;

  Zone({
    required this.id,
    this.envScore = 50,
    this.communityScore = 50,
    this.behaviorFlag = false,
    this.trustScore = 50,
    this.color = 'gray',
    this.lastUpdated,
    this.reportCount = 0,
  });

  Zone copyWith(Map<String, dynamic> data) => Zone(
    id:             data['id']             ?? id,
    envScore:       data['envScore']       ?? envScore,
    communityScore: data['communityScore'] ?? communityScore,
    behaviorFlag:   data['behaviorFlag']   ?? behaviorFlag,
    trustScore:     data['trustScore']     ?? trustScore,
    color:          data['color']          ?? color,
    reportCount:    data['reportCount']    ?? reportCount,
  );

  factory Zone.fromMap(String id, Map<String, dynamic> map) => Zone(
    id:             id,
    envScore:       (map['envScore']       ?? 50).toInt(),
    communityScore: (map['communityScore'] ?? 50).toInt(),
    behaviorFlag:   map['behaviorFlag']    ?? false,
    trustScore:     (map['trustScore']     ?? 50).toInt(),
    color:          map['color']           ?? 'gray',
    reportCount:    (map['reportCount']    ?? 0).toInt(),
  );
}

class KavachProvider extends ChangeNotifier {
  final Map<String, Zone> _zones = {};
  String? currentGeohash;
  bool sosActive = false;
  double behaviorScore = 100;
  ({double lat, double lng})? userLocation;

  Map<String, Zone> get zones => Map.unmodifiable(_zones);

  void setZone(String geohash, Map<String, dynamic> data) {
    _zones[geohash] = _zones[geohash]?.copyWith(data)
        ?? Zone.fromMap(geohash, data);
    notifyListeners();
  }

  void setCurrentGeohash(String g) {
    currentGeohash = g;
    notifyListeners();
  }

  void setSosActive(bool v) {
    sosActive = v;
    notifyListeners();
  }

  void setBehaviorScore(double v) {
    behaviorScore = v;
    notifyListeners();
  }

  void setUserLocation(double lat, double lng) {
    userLocation = (lat: lat, lng: lng);
    notifyListeners();
  }
}
