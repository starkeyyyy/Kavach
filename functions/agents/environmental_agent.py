import os
import requests
import geohash as gh
from firebase_functions import https_fn
from firebase_admin import firestore

MAPS_KEY = os.environ.get("MAPS_API_KEY")

@https_fn.on_call(max_instances=10)
def score_zone(req: https_fn.CallableRequest):
    if not req.auth:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            message="Login required"
        )

    lat: float = req.data["lat"]
    lng: float = req.data["lng"]
    geohash: str = gh.encode(lat, lng, precision=6)
    db = firestore.client()

    # 1. Street View metadata (checks if panorama exists — free tier)
    sv_res = requests.get(
        "https://maps.googleapis.com/maps/api/streetview/metadata",
        params={"location": f"{lat},{lng}", "key": MAPS_KEY},
        timeout=5,
    )
    has_street_view = sv_res.json().get("status") == "OK"

    # 2. Places API: police / hospitals within 300m (safety positive)
    police_res = requests.get(
        "https://maps.googleapis.com/maps/api/place/nearbysearch/json",
        params={"location": f"{lat},{lng}", "radius": 300,
                "type": "police", "key": MAPS_KEY},
        timeout=5,
    )
    police_count = len(police_res.json().get("results", []))

    # 3. Places API: waste / dumps within 200m (safety negative)
    waste_res = requests.get(
        "https://maps.googleapis.com/maps/api/place/nearbysearch/json",
        params={"location": f"{lat},{lng}", "radius": 200,
                "keyword": "garbage dump waste", "key": MAPS_KEY},
        timeout=5,
    )
    waste_count = len(waste_res.json().get("results", []))

    # Score computation
    env_score = 50
    if police_count > 0:  env_score += 20
    if police_count > 1:  env_score += 10
    if not has_street_view: env_score -= 25
    if waste_count > 0:   env_score -= 15
    env_score = max(0, min(100, env_score))

    db.document(f"zones/{geohash}").set(
        {"envScore": env_score, "lastUpdated": firestore.SERVER_TIMESTAMP},
        merge=True,
    )

    return {"geohash": geohash, "envScore": env_score}
