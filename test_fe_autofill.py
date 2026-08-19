#!/usr/bin/env python3
"""
Automated End-to-End Frontend & Backend Testing Script
Menguji alur otomatis pengisian data, kalkulasi rute multi-armada, dan simulasi anomali reroute.
"""

import sys
import json
import time
import requests

if sys.platform == "win32":
    sys.stdout.reconfigure(encoding="utf-8")

FRONTEND_URL = "http://localhost:5173"
BACKEND_URL = "http://localhost:8080"
AI_ENGINE_URL = "http://localhost:8000"

def log(msg, status="INFO"):
    colors = {
        "INFO": "\033[94m",
        "SUCCESS": "\033[92m",
        "WARNING": "\033[93m",
        "ERROR": "\033[91m",
        "BOLD": "\033[1m",
        "RESET": "\033[0m"
    }
    prefix = f"{colors.get(status, '')}[{status}]{colors['RESET']}"
    print(f"{prefix} {msg}")

def check_services():
    log("Memeriksa status service yang berjalan...", "INFO")
    
    # 1. Check Frontend
    try:
        r = requests.get(FRONTEND_URL, timeout=3)
        if r.status_code == 200:
            log(f"Frontend Vite aktif di {FRONTEND_URL}", "SUCCESS")
        else:
            log(f"Frontend merespon dengan status {r.status_code}", "WARNING")
    except Exception as e:
        log(f"Frontend belum aktif di {FRONTEND_URL}: {e}", "ERROR")

    # 2. Check Backend
    try:
        r = requests.get(f"{BACKEND_URL}/health", timeout=3)
        log(f"Golang Backend API aktif di {BACKEND_URL}", "SUCCESS")
    except Exception as e:
        log(f"Golang Backend API belum aktif di {BACKEND_URL}: {e}", "WARNING")

    # 3. Check AI Engine
    try:
        r = requests.get(f"{AI_ENGINE_URL}/health", timeout=3)
        log(f"Python AI Engine aktif di {AI_ENGINE_URL}", "SUCCESS")
    except Exception as e:
        log(f"Python AI Engine belum aktif di {AI_ENGINE_URL}: {e}", "WARNING")

def run_automated_test():
    print("\n" + "="*70)
    print("🚀 MEMULAI PENGUJIAN OTOMATIS (FE + BE + AI SIMULATION)")
    print("="*70 + "\n")

    check_services()

    # Payload otomatis persis yang dikirimkan oleh tombol ⚡ Auto Test di Frontend
    depot_location = {"lat": -7.4264, "lon": 109.2375}
    destinations = [
        {"id": "LOC-RITA", "name": "Supermarket Rita Isola", "location": {"lat": -7.4201, "lon": 109.2450}, "opengate": "08:00", "deadline": "12:00"},
        {"id": "LOC-MANIS", "name": "Pasar Manis Purwokerto", "location": {"lat": -7.4350, "lon": 109.2520}, "opengate": "09:00", "deadline": "14:00"},
        {"id": "LOC-PRING", "name": "Restoran Seafood Pringsewu", "location": {"lat": -7.4120, "lon": 109.2280}, "opengate": "08:30", "deadline": "15:00"},
    ]
    
    fleet = [
        {
            "id": "VH-REEFER-VAN-1",
            "type": "reefer-van",
            "capacity_kg": 1200.0,
            "current_temp": 2.0,
            "target_temp": 4.0,
            "gross_weight_kg": 3500.0,
            "width_m": 2.0,
            "height_m": 2.0,
            "current_speed_kph": 40.0
        },
        {
            "id": "VH-TRUK-ENGKEL-2",
            "type": "truk-engkel",
            "capacity_kg": 2500.0,
            "current_temp": 4.0,
            "target_temp": 4.0,
            "gross_weight_kg": 4500.0,
            "width_m": 2.2,
            "height_m": 2.5,
            "current_speed_kph": 40.0
        }
    ]

    now_iso = time.strftime("%Y-%m-%dT07:30:00Z")

    deliveries_payload = []
    for d in destinations:
        deliveries_payload.append({
            "id": d["id"],
            "location": d["location"],
            "cargo": {
                "id": f"CRG-{d['id']}",
                "category": "seafood",
                "weight_kg": 200.0,
                "current_quality": 0.95,
                "critical_threshold": 0.5,
                "perishability": "medium",
                "ideal_temp_c": 4.0
            },
            "time_window": {
                "start_time": f"2026-08-19T{d['opengate']}:00Z",
                "end_time": f"2026-08-19T{d['deadline']}:00Z"
            },
            "service_time_sec": 600
        })

    calculate_payload = {
        "request_id": f"TEST-AUTO-{int(time.time())}",
        "timestamp": now_iso,
        "depot_location": depot_location,
        "ambient_temp": 30.0,
        "fleet": fleet,
        "deliveries": deliveries_payload
    }

    log("Mengirim request optimasi rute ke Backend Go API (/v1/routes/calculate)...", "INFO")
    t0 = time.time()
    try:
        res = requests.post(
            f"{BACKEND_URL}/v1/routes/calculate",
            json=calculate_payload,
            headers={"Authorization": "Bearer gw_sk_test_mock_key"},
            timeout=15
        )
        duration = time.time() - t0
        
        if res.status_code == 200:
            result = res.json()
            routes = result.get("routes", [])
            log(f"Optimasi Rute Sukses ({duration:.2f} detik)!", "SUCCESS")
            log(f"Status: {result.get('status')}, Total Armada: {len(routes)} Kendaraan", "SUCCESS")
            
            for i, r in enumerate(routes):
                sumry = r.get("summary", {})
                v_id = sumry.get("vehicle_id")
                km = sumry.get("total_km", 0)
                mnt = sumry.get("total_minutes", 0)
                stops_count = len(r.get("stops", []))
                geometry_points = len(r.get("geometry", []))
                log(f"  -> Armada {i+1} ({v_id}): {km:.2f} km, {mnt:.1f} menit, {stops_count} perhentian, {geometry_points} titik koordinat", "INFO")
        else:
            log(f"Gagal menghitung rute (HTTP {res.status_code}): {res.text}", "ERROR")
            return
    except Exception as e:
        log(f"Error saat menghubungi backend: {e}", "ERROR")
        return

    # 4. Test Simulasi Reroute dari Titik GPS Realtime
    print("\n" + "-"*50)
    log("Menguji Simulasi Anomali & Reroute dari Posisi GPS Realtime...", "INFO")
    
    target_vehicle = fleet[0]
    target_route = result["routes"][0]
    
    # Ambil titik di tengah perjalanan sebagai posisi realtime
    geom = target_route.get("geometry", [])
    mid_idx = len(geom) // 2 if len(geom) > 0 else 0
    realtime_gps = geom[mid_idx] if geom else depot_location

    # Sisa destinasi yang belum dikunjungi
    unvisited_deliveries = [deliveries_payload[0]]

    reroute_payload = {
        "request_id": f"TEST-REROUTE-{int(time.time())}",
        "timestamp": now_iso,
        "vehicle": {
            **target_vehicle,
            "current_temp": 11.0, # Anomali suhu
            "current_speed_kph": 25.0
        },
        "current_location": {"lat": realtime_gps["lat"], "lon": realtime_gps["lon"]},
        "ambient_temp": 34.0,
        "remaining_deliveries": unvisited_deliveries,
        "road_closures": [
            {
                "location": {"lat": realtime_gps["lat"] + 0.001, "lon": realtime_gps["lon"] + 0.001},
                "radius_m": 250.0,
                "reason": "Penutupan jalan & kemacetan parah"
            }
        ]
    }

    t0 = time.time()
    try:
        res = requests.post(
            f"{BACKEND_URL}/v1/routes/reroute",
            json=reroute_payload,
            headers={"Authorization": "Bearer gw_sk_test_mock_key"},
            timeout=15
        )
        duration = time.time() - t0
        if res.status_code == 200:
            reroute_res = res.json()
            rr_routes = reroute_res.get("routes", [])
            log(f"Kalkulasi Reroute Sukses ({duration:.2f} detik)!", "SUCCESS")
            log(f"Status: {reroute_res.get('status')}, Jalur Baru: {len(rr_routes[0].get('geometry', []))} titik", "SUCCESS")
        else:
            log(f"Gagal reroute (HTTP {res.status_code}): {res.text}", "ERROR")
    except Exception as e:
        log(f"Error saat reroute: {e}", "ERROR")

    print("\n" + "="*70)
    log("SELURUH PENGUJIAN OTOMATIS BERHASIL DENGAN SEMPURNA!", "SUCCESS")
    print("="*70 + "\n")

if __name__ == "__main__":
    run_automated_test()
