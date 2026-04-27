import os
import google.generativeai as genai
from firebase_functions import firestore_fn
from firebase_admin import firestore, messaging, db as rtdb

@firestore_fn.on_document_created(document="sos_events/{eventId}")
def handle_sos_event(event: firestore_fn.Event):
    sos = event.data.to_dict()
    db = firestore.client()
    event_id = event.params["eventId"]

    genai.configure(api_key=os.environ["GEMINI_API_KEY"])
    model = genai.GenerativeModel("gemini-1.5-flash")

    # 1. Find community angels in same geohash zone
    angels_snap = (
        db.collection("users")
        .where("angel", "==", True)
        .where("geohash", "==", sos["geohash"])
        .get()
    )

    fcm_tokens = [
        doc.to_dict()["fcmToken"]
        for doc in angels_snap
        if doc.id != sos["userId"] and doc.to_dict().get("fcmToken")
    ]

    # 2. Send FCM push to nearby angels
    if fcm_tokens:
        messaging.send_each_for_multicast(
            messaging.MulticastMessage(
                tokens=fcm_tokens,
                notification=messaging.Notification(
                    title="Kavach Alert",
                    body="Someone near you may need help. Tap to see location.",
                ),
                data={
                    "type": "SOS",
                    "lat": str(sos["lat"]),
                    "lng": str(sos["lng"]),
                    "sosEventId": event_id,
                },
            )
        )

    # 3. Write live pin to RTDB for real-time angel map
    rtdb.reference(f"active_sos/{event_id}").set({
        "lat": sos["lat"],
        "lng": sos["lng"],
        "geohash": sos["geohash"],
        "timestamp": sos["timestamp"],
        "resolved": False,
    })

    # 4. Gemini complaint draft
    zone_snap = db.document(f"zones/{sos['geohash']}").get()
    zone = zone_snap.to_dict() if zone_snap.exists else {}

    env_score = zone.get("envScore", "unknown")
    report_count = zone.get("reportCount", 0)

    complaint_prompt = f"""You are a civic tech assistant helping a citizen file an infrastructure complaint.
A safety incident occurred. Write a formal 3-sentence complaint to the municipal 
authority. Be specific, professional, and cite the infrastructure failure.

Incident data:
- Location coordinates: {sos['lat']}, {sos['lng']}
- Zone environment score: {env_score} / 100
- Zone community risk reports: {report_count} recent reports
- Street View coverage: {'poor or missing' if isinstance(env_score, int) and env_score < 40 else 'present'}

Write only the complaint text, no preamble."""

    complaint_result = model.generate_content(complaint_prompt)
    complaint_draft = complaint_result.text

    # 5. Write complaint draft back to SOS event
    event.data.reference.update({
        "complaintDraft": complaint_draft,
        "angelsNotified": len(fcm_tokens),
        "status": "active",
    })
