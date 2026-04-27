import json
import firebase_admin
from firebase_admin import credentials, firestore
from datetime import datetime, timezone
import sys

# Usage: python seed_firestore.py path/to/serviceAccountKey.json

if len(sys.argv) < 2:
    print("Please provide the path to serviceAccountKey.json")
    sys.exit(1)

cred_path = sys.argv[1]
cred = credentials.Certificate(cred_path)
firebase_admin.initialize_app(cred)
db = firestore.client()

with open("assets/kavach-seed-data.json") as f:
    seed_data = json.load(f)

batch = db.batch()
for zone in seed_data["zones"]:
    ref = db.document(f"zones/{zone['geohash']}")
    batch.set(ref, {**zone, "lastUpdated": datetime.now(timezone.utc)})

batch.commit()
print(f"Seeded {len(seed_data['zones'])} zones.")
