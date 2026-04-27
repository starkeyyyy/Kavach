import 'package:dart_geohash/dart_geohash.dart';

class GeohashService {
  static String encode(double lat, double lng, {int precision = 6}) {
    return GeoHash.fromDecimalDegrees(lng, lat, precision: precision).hash;
  }

  static List<String> neighbors(String geohash) {
    return GeoHash(geohash).neighbors.values.toList();
  }
}
