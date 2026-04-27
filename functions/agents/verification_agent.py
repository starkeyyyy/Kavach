import os
import json
import hashlib
from datetime import datetime, timezone
from firebase_functions import https_fn
from firebase_admin import storage
from google.cloud import logging as cloud_logging

logging_client = cloud_logging.Client()

@https_fn.on_call(max_instances=5)
def create_evidence_packet(req: https_fn.CallableRequest):
    if not req.auth:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            message="Login required"
        )

    data = req.data
    timestamp = datetime.now(timezone.utc).isoformat()

    # Canonical payload — ordering matters for hash consistency
    payload = json.dumps({
        "userId":    data["userId"],
        "eventType": data["eventType"],
        "lat":       data["lat"],
        "lng":       data["lng"],
        "geohash":   data["geohash"],
        "timestamp": timestamp,
        "version":   "1.0",
    }, sort_keys=True)

    evidence_hash = hashlib.sha256(payload.encode()).hexdigest()

    # Write to Cloud Logging (append-only — cannot be deleted via API)
    log = logging_client.logger("kavach-evidence-trail")
    log.log_struct(
        {
            "hash": evidence_hash,
            "payload": payload,
            "timestamp": timestamp,
            "source": "VerificationAgent",
        },
        severity="ALERT",
        labels={
            "eventType": data["eventType"],
            "userId": data["userId"],
            "geohash": data["geohash"],
            "hash": evidence_hash,
        },
    )

    # Save raw packet to Cloud Storage
    bucket = storage.bucket()
    filename = f"evidence/{data['userId']}/{timestamp}_{evidence_hash[:8]}.json"
    blob = bucket.blob(filename)
    blob.upload_from_string(
        payload,
        content_type="application/json",
        timeout=10,
    )
    blob.metadata = {"sha256": evidence_hash,
                     "eventType": data["eventType"],
                     "userId": data["userId"]}
    blob.patch()

    return {"evidenceHash": evidence_hash,
            "filename": filename,
            "timestamp": timestamp}
