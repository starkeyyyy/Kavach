import 'package:flutter/material.dart';
import '../widgets/zone_briefing_card.dart';

class ZoneDetailScreen extends StatelessWidget {
  const ZoneDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>;

    return Scaffold(
      appBar: AppBar(
        title: Text('Zone ${args['geohash']}'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            ZoneBriefingCard(zone: args),
            const SizedBox(height: 20),
            // Additional details could go here
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Full details for this trust corridor zone are analyzed in real-time by Kavach agents.',
                style: TextStyle(color: Color(0xFF888888), fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
