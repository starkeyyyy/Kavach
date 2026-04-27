import 'package:dart_geohash/dart_geohash.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../constants/colors.dart';

class TrustScoreResult {
  final int trustScore;
  final String color;
  TrustScoreResult(this.trustScore, this.color);
}

class TrustScoreService {
  static TrustScoreResult compute({
    int envScore = 50,
    int communityScore = 50,
    bool behaviorFlag = false,
  }) {
    final behavior = behaviorFlag ? 20 : 50;
    final trustScore = (envScore * 0.30 +
            communityScore * 0.50 +
            behavior * 0.20)
        .round()
        .clamp(0, 100);

    return TrustScoreResult(
      trustScore,
      TrustColors.labelFromScore(trustScore),
    );
  }

  /// Returns the 4 corner LatLng coordinates of a geohash cell
  static List<LatLng> geohashToCorners(String geohash) {
    final gh = GeoHash(geohash);
    final box = gh.toBoundingBox();
    return [
      LatLng(box.minLatitude, box.minLongitude),
      LatLng(box.maxLatitude, box.minLongitude),
      LatLng(box.maxLatitude, box.maxLongitude),
      LatLng(box.minLatitude, box.maxLongitude),
    ];
  }
}
