import requests
import json

DEPOT_LOCATION = {"lat": -7.4264, "lon": 109.2375}
ANOMALY_LOCATION = {"lat": -7.4250, "lon": 109.2380}

print("=" * 70)
print("1. TESTING PYTHON AI ENGINE DIRECTLY (http://localhost:8000/api/v1/reroute)")
print("=" * 70)

ai_payload = {
    "request_id": "test-ai-reroute-depot",
    "timestamp": "2026-08-19T03:55:00Z",
    "vehicle": {
        "id": "VH-REEFER-VAN-1",
        "type": "reefer-van",
        "capacity_kg": 1000,
        "current_temp": 18.5,
        "target_temp": 4.0,
        "current_speed_kph": 30.0,
        "sensor_health": "DEGRADED"
    },
    "current_location": ANOMALY_LOCATION,
    "depot_location": DEPOT_LOCATION,
    "remaining_deliveries": [
        {
            "id": "DELIV-1",
            "location": {"lat": -7.4200, "lon": 109.2400},
            "cargo": {
                "id": "CRG-1",
                "category": "seafood",
                "weight_kg": 100,
                "current_quality": 0.9,
                "critical_threshold": 0.5,
                "perishability": "medium",
                "ideal_temp_c": 4.0
            },
            "time_window": {"start_time": "2026-08-19T03:50:00Z", "end_time": "2026-08-19T08:00:00Z"},
            "service_time_sec": 300
        }
    ],
    "ambient_temp": 32.0,
    "road_closures": []
}

ai_resp = requests.post("http://localhost:8000/api/v1/reroute", json=ai_payload)
print(f"AI Engine Response Code: {ai_resp.status_code}")
if ai_resp.status_code == 200:
    data = ai_resp.json()
    route = data["routes"][0]
    print(f"Status: {data['status']}")
    print(f"Vehicle ID: {route['vehicle_id']}")
    print("Steps in order:")
    for idx, s in enumerate(route["steps"]):
        print(f"  Step {idx + 1}: ID={s['node_id']} Loc=({s['location']['lat']}, {s['location']['lon']}) Distance={s.get('distance_km', 0)} km")
    
    last_step = route["steps"][-1]
    is_depot_match = (
        abs(last_step["location"]["lat"] - DEPOT_LOCATION["lat"]) < 1e-5 and
        abs(last_step["location"]["lon"] - DEPOT_LOCATION["lon"]) < 1e-5
    )
    print(f"-> Verification: Final step is DEPOT at Warehouse ({DEPOT_LOCATION['lat']}, {DEPOT_LOCATION['lon']})? {is_depot_match}")
else:
    print(f"AI Error: {ai_resp.text}")

print("\n" + "=" * 70)
print("2. TESTING GOLANG BACKEND API (http://localhost:8080/v1/routes/reroute)")
print("=" * 70)

go_payload = {
    "request_id": "test-go-reroute-depot",
    "timestamp": "2026-08-19T03:55:00Z",
    "vehicle": {
        "id": "VH-REEFER-VAN-1",
        "type": "reefer-van",
        "capacity_kg": 1000,
        "current_temp": 18.5,
        "target_temp": 4.0,
        "current_speed_kph": 30.0,
        "sensor_health": "DEGRADED"
    },
    "current_location": ANOMALY_LOCATION,
    "depot_location": DEPOT_LOCATION,
    "remaining_deliveries": [
        {
            "id": "DELIV-1",
            "location": {"lat": -7.4200, "lon": 109.2400},
            "cargo": {
                "id": "CRG-1",
                "category": "seafood",
                "weight_kg": 100,
                "current_quality": 0.9,
                "critical_threshold": 0.5,
                "perishability": "medium",
                "ideal_temp_c": 4.0
            },
            "time_window": {"start_time": "2026-08-19T03:50:00Z", "end_time": "2026-08-19T08:00:00Z"},
            "service_time_sec": 300
        }
    ],
    "ambient_temp": 32.0,
    "road_closures": []
}

go_resp = requests.post(
    "http://localhost:8080/v1/routes/reroute",
    headers={"Authorization": "Bearer gw_sk_test_mock_key", "Content-Type": "application/json"},
    json=go_payload
)
print(f"Go Backend Response Code: {go_resp.status_code}")
if go_resp.status_code == 200:
    data = go_resp.json()
    route = data["routes"][0]
    print(f"Status: {data['status']}")
    print("Steps in Frontend Response:")
    for idx, s in enumerate(route["stops"]):
        print(f"  Stop {idx + 1}: ID={s['id']} Loc=({s['location']['lat']}, {s['location']['lon']})")
    
    last_stop = route["stops"][-1]
    is_depot_match = (
        abs(last_stop["location"]["lat"] - DEPOT_LOCATION["lat"]) < 1e-5 and
        abs(last_stop["location"]["lon"] - DEPOT_LOCATION["lon"]) < 1e-5
    )
    print(f"-> Verification: Final stop is DEPOT at Warehouse ({DEPOT_LOCATION['lat']}, {DEPOT_LOCATION['lon']})? {is_depot_match}")
else:
    print(f"Go Error: {go_resp.text}")
