import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../constants/colors.dart';
import '../constants/env.dart';

class ZoneBriefingCard extends StatefulWidget {
  final Map<String, dynamic> zone;
  const ZoneBriefingCard({super.key, required this.zone});

  @override
  State<ZoneBriefingCard> createState() => _ZoneBriefingCardState();
}

class _ZoneBriefingCardState extends State<ZoneBriefingCard> {
  String? _briefing;
  bool _loading = false;

  Future<void> _fetchBriefing() async {
    setState(() => _loading = true);

    final model = GenerativeModel(
      model: 'gemini-1.5-flash',
      apiKey: Env.geminiApiKey,
    );

    final prompt = '''
You are a city safety assistant. Write a 2-sentence plain-language safety 
briefing for a user about to enter this zone. Be direct and practical.

Zone data:
- Trust score: ${widget.zone['trustScore']}/100 (${widget.zone['color']})
- Environmental score: ${widget.zone['envScore']}/100
- Community score: ${widget.zone['communityScore']}/100
- Recent reports: ${widget.zone['reportCount']}
- Latest community note: ${widget.zone['lastGeminiReason'] ?? 'none'}

Write only the 2-sentence briefing.''';

    final result = await model.generateContent([Content.text(prompt)]);
    setState(() {
      _briefing = result.text;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = TrustColors.fromScore(
        widget.zone['trustScore'] as int?);
    final label = (widget.zone['color'] as String? ?? 'gray').toUpperCase();

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A18),
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: color, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$label ZONE',
                  style: TextStyle(color: color, fontSize: 12,
                      fontWeight: FontWeight.w700, letterSpacing: 1)),
              Text('${widget.zone['trustScore']}/100',
                  style: const TextStyle(color: Colors.white,
                      fontSize: 20, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _chip('Env: ${widget.zone['envScore']}'),
              const SizedBox(width: 12),
              _chip('Community: ${widget.zone['communityScore']}'),
              const SizedBox(width: 12),
              _chip('Reports: ${widget.zone['reportCount']}'),
            ],
          ),
          const SizedBox(height: 12),
          if (_briefing != null)
            Text(_briefing!,
                style: const TextStyle(color: Color(0xFFCCCCCC), fontSize: 14,
                    height: 1.5))
          else
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F6E56),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: _loading ? null : _fetchBriefing,
              child: _loading
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Get AI briefing',
                      style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
    );
  }

  Widget _chip(String text) => Text(text,
      style: const TextStyle(color: Color(0xFF888888), fontSize: 12));
}
