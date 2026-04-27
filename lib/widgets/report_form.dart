import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:dart_geohash/dart_geohash.dart';
import '../providers/kavach_provider.dart';

class ReportForm extends StatefulWidget {
  final VoidCallback? onSubmit;
  const ReportForm({super.key, this.onSubmit});

  @override
  State<ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<ReportForm> {
  static const _categories = [
    'dark_area', 'garbage', 'harassment', 'suspicious', 'other',
  ];

  String? _selected;
  final _noteController = TextEditingController();

  Future<void> _submitReport() async {
    if (_selected == null) return;
    final provider = context.read<KavachProvider>();
    final loc = provider.userLocation;
    final user = FirebaseAuth.instance.currentUser;
    if (loc == null || user == null) return;

    final geohash = GeoHash.fromDecimalDegrees(
      loc.lng, loc.lat, precision: 6,
    ).hash;

    await FirebaseFirestore.instance.collection('reports').add({
      'userId': user.uid,
      'lat': loc.lat,
      'lng': loc.lng,
      'geohash': geohash,
      'category': _selected,
      'note': _noteController.text.substring(
          0, _noteController.text.length.clamp(0, 200)),
      'upvotes': 0,
      'downvotes': 0,
      'timestamp': FieldValue.serverTimestamp(),
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Report submitted — Community Agent is analyzing.'),
          backgroundColor: Color(0xFF1D9E75),
        ),
      );
      setState(() { _selected = null; _noteController.clear(); });
      widget.onSubmit?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Report this area',
              style: TextStyle(color: Colors.white,
                  fontSize: 18, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: _categories.map((cat) {
              final sel = _selected == cat;
              return GestureDetector(
                onTap: () => setState(() => _selected = cat),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? const Color(0xFF1D9E75) : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: sel ? const Color(0xFF1D9E75)
                                   : const Color(0xFF444444)),
                  ),
                  child: Text(cat.replaceAll('_', ' '),
                      style: TextStyle(
                          color: sel ? Colors.white : const Color(0xFF888888),
                          fontSize: 13)),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _noteController,
            maxLength: 200,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Add a note (optional)',
              hintStyle: TextStyle(color: Color(0xFF555555)),
              filled: true,
              fillColor: Color(0xFF222222),
              border: OutlineInputBorder(borderSide: BorderSide.none,
                  borderRadius: BorderRadius.all(Radius.circular(8))),
              counterStyle: TextStyle(color: Color(0xFF555555)),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _selected != null
                    ? const Color(0xFF1D9E75) : const Color(0xFF333333),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _selected != null ? _submitReport : null,
              child: const Text('Submit report',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w600, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }
}
