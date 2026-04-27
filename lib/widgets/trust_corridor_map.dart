import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import '../providers/kavach_provider.dart';
import '../constants/colors.dart';
import '../constants/map_style.dart';
import '../services/trust_score_service.dart';

class TrustCorridorMap extends StatefulWidget {
  const TrustCorridorMap({super.key});

  @override
  State<TrustCorridorMap> createState() => _TrustCorridorMapState();
}

class _TrustCorridorMapState extends State<TrustCorridorMap> {
  GoogleMapController? _controller;
  String? _mapStyle;
  final Set<Polygon> _polygons = {};

  @override
  void initState() {
    super.initState();
    _loadMapStyle();
    _listenToZones();
  }

  Future<void> _loadMapStyle() async {
    final style = await loadMapStyle();
    setState(() => _mapStyle = style);
    _controller?.setMapStyle(style);
  }

  void _listenToZones() {
    FirebaseFirestore.instance
        .collection('zones')
        .snapshots()
        .listen((snap) {
      final provider = context.read<KavachProvider>();
      final newPolygons = <Polygon>{};

      for (final doc in snap.docs) {
        final data = doc.data();
        provider.setZone(doc.id, {'id': doc.id, ...data});

        final color = TrustColors.fromScore(data['trustScore'] as int?);
        final corners = TrustScoreService.geohashToCorners(doc.id);

        newPolygons.add(Polygon(
          polygonId: PolygonId(doc.id),
          points: corners,
          fillColor: color.withOpacity(0.33),
          strokeColor: color,
          strokeWidth: 2,
          consumeTapEvents: true,
          onTap: () => _onZoneTap(doc.id, data),
        ));
      }

      setState(() {
        _polygons
          ..clear()
          ..addAll(newPolygons);
      });
    });
  }

  void _onZoneTap(String geohash, Map<String, dynamic> data) {
    Navigator.of(context).pushNamed(
      '/zone-detail',
      arguments: {'geohash': geohash, ...data},
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<KavachProvider>().userLocation;

    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: LatLng(loc?.lat ?? 28.6139, loc?.lng ?? 77.2090),
        zoom: 13,
      ),
      onMapCreated: (c) {
        _controller = c;
        if (_mapStyle != null) c.setMapStyle(_mapStyle);
      },
      myLocationEnabled: true,
      myLocationButtonEnabled: true,
      polygons: _polygons,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }
}
