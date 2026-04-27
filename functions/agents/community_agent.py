import os
import json
import google.generativeai as genai
from firebase_functions import firestore_fn
from firebase_admin import firestore

@firestore_fn.on_document_created(document="reports/{reportId}")
def process_community_report(event: firestore_fn.Event):
    report = event.data.to_dict()
    db = firestore.client()

    genai.configure(api_key=os.environ["GEMINI_API_KEY"])
    model = genai.GenerativeModel("gemini-1.5-flash")

    zone_ref = db.document(f"zones/{report['geohash']}")
    zone_snap = zone_ref.get()
    zone = zone_snap.to_dict() if zone_snap.exists else {}

    prompt = f"""You are a city safety analyst for an Indian urban area.
Analyze this safety report and return ONLY valid JSON, no markdown, no explanation.

New report:
- Category: {report.get('category')}
- Geohash zone: {report.get('geohash')}

Current zone context:
- envScore: {zone.get('envScore', 'unknown')}
- communityScore: {zone.get('communityScore', 'unknown')}
- Total reports in zone: {zone.get('reportCount', 0)}
- Recent upvotes on similar reports: {report.get('upvotes', 0)}

Return this exact JSON structure:
{{
  "riskScore": <integer 0-100, where 100 = maximum danger>,
  "reasoning": "<one sentence under 20 words>",
  "recommendedColor": "<green|amber|red>",
  "proactiveAlert": "<short push notification text if riskScore > 60, else null>"
}}"""

    try:
        result = model.generate_content(prompt)
        text = result.text.replace("json", "").replace("", "").strip()
        parsed = json.loads(text)

        new_community_score = 100 - parsed["riskScore"]
        new_report_count = (zone.get("reportCount") or 0) + 1

        zone_ref.set({
            "communityScore": new_community_score,
            "reportCount": new_report_count,
            "lastGeminiReason": parsed["reasoning"],
        }, merge=True)

        event.data.reference.update({"geminiRisk": parsed["riskScore"]})

        # Recompute trust score
        env_score = zone.get("envScore", 50)
        behavior_flag = zone.get("behaviorFlag", False)
        behavior = 20 if behavior_flag else 50
        trust_score = round(env_score * 0.30 +
                            new_community_score * 0.50 +
                            behavior * 0.20)
        trust_score = max(0, min(100, trust_score))
        color = ("green" if trust_score >= 70
                 else "amber" if trust_score >= 40
                 else "red")

        zone_ref.set(
            {"trustScore": trust_score, "color": color}, merge=True
        )

    except Exception as e:
        print(f"Community agent error: {e}")
