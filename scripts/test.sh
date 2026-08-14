#!/usr/bin/env bash
# =============================================================================
# BIOPATH End-to-End Test Script
# Tests both the Go API (port 8080) and the Python AI Engine (port 8000)
#
# Usage:
#   chmod +x test.sh && ./test.sh
#   ./test.sh --api-key gw_sk_your_key   # if you have a real API key
#   ./test.sh --skip-auth                # test without auth header
# =============================================================================
set -euo pipefail

# ── Config ───────────────────────────────────────────────────────────────────
GO_API="http://localhost:8080"
AI_ENGINE="http://localhost:8000"
API_KEY="${BIOPATH_API_KEY:-gw_sk_test_mock_key}"
SKIP_AUTH=false
PASS=0
FAIL=0

# ── Parse args ────────────────────────────────────────────────────────────────
while [[ $# -gt 0 ]]; do
  case $1 in
    --api-key) API_KEY="$2"; shift 2 ;;
    --skip-auth) SKIP_AUTH=true; shift ;;
    *) echo "Unknown arg: $1"; exit 1 ;;
  esac
done

# ── Colors ────────────────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

# ── Helpers ───────────────────────────────────────────────────────────────────
header() { echo -e "\n${CYAN}${BOLD}══ $1 ══${NC}"; }
pass()   { echo -e "  ${GREEN}✔ PASS${NC} $1"; ((++PASS)); }
fail()   { echo -e "  ${RED}✘ FAIL${NC} $1"; ((++FAIL)); }
info()   { echo -e "  ${YELLOW}→${NC} $1"; }

auth_header() {
  if [[ "$SKIP_AUTH" == "true" ]]; then echo ""; else echo "-H 'Authorization: Bearer $API_KEY'"; fi
}

# Run curl, print pretty JSON to stderr, return HTTP status code via stdout
do_curl() {
  local label="$1"; local method="$2"; local url="$3"; local body="${4:-}"
  local auth; auth=$(auth_header)
  local cmd="curl -s -o /tmp/biopath_resp.json -w '%{http_code}' -X $method"
  cmd="$cmd -H 'Content-Type: application/json'"
  [[ -n "$auth" ]] && cmd="$cmd $auth"
  [[ -n "$body" ]] && cmd="$cmd -d '$body'"
  cmd="$cmd '$url'"

  local status
  status=$(eval "$cmd" 2>/dev/null || echo "000")
  local body_out
  body_out=$(cat /tmp/biopath_resp.json 2>/dev/null || echo "{}")

  # >&2 so that status=$(do_curl ...) only captures the final echo, not display output
  info "$method $url  →  HTTP $status" >&2
  if command -v python3 &>/dev/null; then
    # Truncate geometry arrays for cleaner terminal output
    cat /tmp/biopath_resp.json | python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
    if isinstance(d, dict) and "geometry" in d and isinstance(d["geometry"], list):
        pts = len(d["geometry"])
        if pts > 0:
            d["geometry"] = [f"... {pts} points omitted for readability ..."]
    print(json.dumps(d, indent=2))
except:
    pass
' | head -40 >&2 || echo "$body_out" | head -10 >&2
  else
    echo "$body_out" | head -20 >&2
  fi
  echo "$status"  # stdout only — captured by caller
}

check() {
  local label="$1"; local expected="$2"; local actual="$3"
  if [[ "$actual" == "$expected" || ( "$expected" == "2xx" && "$actual" =~ ^2 ) ]]; then
    pass "$label (HTTP $actual)"
  else
    fail "$label — expected HTTP $expected, got $actual"
  fi
}

# =============================================================================
# Shared mock payload — Purwokerto coordinates
# Depot: Pasar Wage, Purwokerto
# Deliveries: 2 stops around Purwokerto
# =============================================================================
NOW=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
FUTURE1=$(date -u -d "+2 hours" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date -u -v+2H +"%Y-%m-%dT%H:%M:%SZ")
FUTURE2=$(date -u -d "+4 hours" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date -u -v+4H +"%Y-%m-%dT%H:%M:%SZ")
FUTURE3=$(date -u -d "+3 hours" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date -u -v+3H +"%Y-%m-%dT%H:%M:%SZ")
FUTURE4=$(date -u -d "+5 hours" +"%Y-%m-%dT%H:%M:%SZ" 2>/dev/null || date -u -v+5H +"%Y-%m-%dT%H:%M:%SZ")
REQ_ID="test-$(date +%s)"

OPTIMIZE_PAYLOAD=$(cat <<EOF
{
  "request_id": "$REQ_ID",
  "timestamp": "$NOW",
  "depot_location": { "lat": -7.4264, "lon": 109.2375 },
  "ambient_temp": 30.5,
  "fleet": [
    {
      "id": "VH-001",
      "type": "A",
      "capacity_kg": 800.0,
      "current_temp": 4.2,
      "target_temp": 4.0,
      "gross_weight_kg": 3500.0,
      "width_m": 2.1,
      "height_m": 2.5,
      "current_speed_kph": 35.0
    }
  ],
  "deliveries": [
    {
      "id": "DEL-001",
      "location": { "lat": -7.4183, "lon": 109.2512 },
      "cargo": {
        "id": "CRG-001",
        "category": "Fish",
        "weight_kg": 120.0,
        "current_quality": 0.95,
        "critical_threshold": 0.6,
        "perishability": "fast",
        "ideal_temp_c": 2.0
      },
      "time_window": {
        "start_time": "$FUTURE1",
        "end_time": "$FUTURE2"
      },
      "service_time_sec": 600
    },
    {
      "id": "DEL-002",
      "location": { "lat": -7.4350, "lon": 109.2290 },
      "cargo": {
        "id": "CRG-002",
        "category": "Vegetables",
        "weight_kg": 200.0,
        "current_quality": 0.90,
        "critical_threshold": 0.5,
        "perishability": "medium",
        "ideal_temp_c": 8.0
      },
      "time_window": {
        "start_time": "$FUTURE3",
        "end_time": "$FUTURE4"
      },
      "service_time_sec": 480
    }
  ],
  "road_closures": []
}
EOF
)

REROUTE_PAYLOAD=$(cat <<EOF
{
  "request_id": "reroute-$(date +%s)",
  "timestamp": "$NOW",
  "vehicle": {
    "id": "VH-001",
    "type": "A",
    "capacity_kg": 800.0,
    "current_temp": 8.5,
    "target_temp": 4.0,
    "gross_weight_kg": 3500.0,
    "current_speed_kph": 28.0
  },
  "current_location": { "lat": -7.4220, "lon": 109.2400 },
  "ambient_temp": 31.0,
  "remaining_deliveries": [
    {
      "id": "DEL-002",
      "location": { "lat": -7.4350, "lon": 109.2290 },
      "cargo": {
        "id": "CRG-002",
        "category": "Vegetables",
        "weight_kg": 200.0,
        "current_quality": 0.75,
        "critical_threshold": 0.5,
        "perishability": "medium",
        "ideal_temp_c": 8.0
      },
      "time_window": {
        "start_time": "$FUTURE3",
        "end_time": "$FUTURE4"
      },
      "service_time_sec": 480
    }
  ],
  "road_closures": [
    {
      "location": { "lat": -7.4280, "lon": 109.2350 },
      "radius_m": 100.0,
      "reason": "Flooding at Jl. Jenderal Sudirman"
    }
  ]
}
EOF
)

# =============================================================================
echo -e "\n${BOLD}╔═══════════════════════════════════════════╗"
echo      "║    BIOPATH Integration Test Runner        ║"
echo -e   "╚═══════════════════════════════════════════╝${NC}"
echo -e "  Go API   : ${YELLOW}$GO_API${NC}"
echo -e "  AI Engine: ${YELLOW}$AI_ENGINE${NC}"
echo -e "  API Key  : ${YELLOW}${API_KEY:0:12}...${NC}"

# =============================================================================
header "1. Health Checks (no auth required)"

status=$(do_curl "Go API health" GET "$GO_API/health")
check "Go API /health" "2xx" "$status"

status=$(do_curl "AI Engine health" GET "$AI_ENGINE/health")
check "AI Engine /health" "2xx" "$status"

# =============================================================================
header "2. AI Engine — Direct Tests (port 8000)"

status=$(do_curl "AI optimize" POST "$AI_ENGINE/api/v1/optimize" "$OPTIMIZE_PAYLOAD")
check "AI Engine POST /api/v1/optimize" "2xx" "$status"

status=$(do_curl "AI reroute" POST "$AI_ENGINE/api/v1/reroute" "$REROUTE_PAYLOAD")
check "AI Engine POST /api/v1/reroute" "2xx" "$status"

status=$(do_curl "AI food-categories" GET "$AI_ENGINE/api/v1/food-categories")
check "AI Engine GET /api/v1/food-categories" "2xx" "$status"

# =============================================================================
header "3. Go Backend — BIOPATH Routes (port 8080, via AI engine)"

status=$(do_curl "Go calculate route" POST "$GO_API/v1/routes/calculate" "$OPTIMIZE_PAYLOAD")
check "Go API POST /v1/routes/calculate" "2xx" "$status"

# Extract request_id from response for cache lookup
CACHED_ID=$(cat /tmp/biopath_resp.json | python3 -c "import sys,json; d=json.load(sys.stdin); print(d.get('request_id',''))" 2>/dev/null || echo "")
if [[ -n "$CACHED_ID" ]]; then
  status=$(do_curl "Go get cached route" GET "$GO_API/v1/routes/$CACHED_ID")
  check "Go API GET /v1/routes/$CACHED_ID (Redis cache)" "2xx" "$status"
fi

status=$(do_curl "Go reroute" POST "$GO_API/v1/routes/reroute" "$REROUTE_PAYLOAD")
check "Go API POST /v1/routes/reroute" "2xx" "$status"

status=$(do_curl "Go food-categories" GET "$GO_API/v1/food-categories")
check "Go API GET /v1/food-categories" "2xx" "$status"

# =============================================================================
header "4. Go Backend — Gateway Routes (mock providers)"

CHAT_PAYLOAD='{"provider":"openai","model":"gpt-4o","messages":[{"role":"user","content":"Apa itu BIOPATH?"}]}'
status=$(do_curl "Go chat" POST "$GO_API/v1/chat" "$CHAT_PAYLOAD")
check "Go API POST /v1/chat (mock)" "2xx" "$status"

EMBED_PAYLOAD='{"provider":"openai","model":"text-embedding-3-small","input":"Cold chain logistics Purwokerto"}'
status=$(do_curl "Go embedding" POST "$GO_API/v1/embedding" "$EMBED_PAYLOAD")
check "Go API POST /v1/embedding (mock)" "2xx" "$status"

TRANSLATE_PAYLOAD='{"provider":"gemini","model":"gemini-2.0-flash","text":"Pengiriman bahan makanan segar ke pasar Purwokerto","target_language":"English"}'
status=$(do_curl "Go translate" POST "$GO_API/v1/translate" "$TRANSLATE_PAYLOAD")
check "Go API POST /v1/translate (mock)" "2xx" "$status"

SUMMARIZE_PAYLOAD='{"provider":"gemini","model":"gemini-2.0-flash","text":"BIOPATH adalah sistem optimasi rute pengiriman cold chain berbasis AI untuk pasar Purwokerto. Sistem ini menggunakan algoritma OR-Tools untuk VRP dan XGBoost untuk prediksi ETA."}'
status=$(do_curl "Go summarize" POST "$GO_API/v1/summarize" "$SUMMARIZE_PAYLOAD")
check "Go API POST /v1/summarize (mock)" "2xx" "$status"

# =============================================================================
header "5. Go Backend — Not-Yet-Implemented (expect 501)"

status=$(do_curl "Shipments list" GET "$GO_API/v1/shipments")
check "Go API GET /v1/shipments (501 Not Implemented)" "501" "$status"

status=$(do_curl "Vehicles list" GET "$GO_API/v1/vehicles")
check "Go API GET /v1/vehicles (501 Not Implemented)" "501" "$status"

# =============================================================================
header "6. Frontend Field Validation — route response shape"
# Re-run calculate to get a fresh response for field inspection

status=$(do_curl "Go calculate (field check)" POST "$GO_API/v1/routes/calculate" "$OPTIMIZE_PAYLOAD")
check "Go API POST /v1/routes/calculate (field check)" "2xx" "$status"

echo "  Checking frontend-required fields in response..." >&2
python3 - > /tmp/biopath_field_check.log 2>&1 <<'PYEOF'
import json, sys

with open("/tmp/biopath_resp.json") as f:
    data = json.load(f)

GREEN = "\033[0;32m"; RED = "\033[0;31m"; NC = "\033[0m"
ok = 0; bad = 0

def chk(label, value, expect_notnull=True):
    global ok, bad
    is_missing = value is None if expect_notnull else value is not None
    if is_missing:
        tag = "MISSING" if expect_notnull else "SHOULD BE NULL"
        print(f"{RED}✘{NC} {tag}  {label}")
        bad += 1
    else:
        display = str(value)[:50] if value is not None else "null"
        print(f"{GREEN}✔{NC} {label} = {display}")
        ok += 1

# ── Top-level ─────────────────────────────────────────────────────────────
chk("status",           data.get("status"))
chk("confidence_score", data.get("confidence_score"))
chk("computed_ms",      data.get("computed_ms"))          # was optimization_time_ms
chk("alerts (list)",    data.get("alerts") if data.get("alerts") is not None else None)
chk("dropped_stop_ids", data.get("dropped_stop_ids") if data.get("dropped_stop_ids") is not None else None)

# ── Summary block → drives "18 menit · 4.6 km" ───────────────────────────
s = data.get("summary")
if not s:
    print(f"{RED}✘{NC} MISSING  summary block")
    bad += 1
else:
    chk("summary.vehicle_id",    s.get("vehicle_id"))
    chk("summary.total_minutes", s.get("total_minutes"))   # "18 menit"
    chk("summary.total_km",      s.get("total_km"))        # "4.6 km"
    chk("summary.quality_loss",  s.get("quality_loss") if s.get("quality_loss") is not None else None)

# ── Stops list → drives stop cards ───────────────────────────────────────
stops = data.get("stops", [])
if not stops:
    print(f"{RED}✘{NC} MISSING  stops[] is EMPTY")
    bad += 1
else:
    first = stops[0]
    chk("stops[0].id",             first.get("id"))
    chk("stops[0].eta",            first.get("eta"))            # "15:33:31"
    chk("stops[0].travel_minutes", first.get("travel_minutes"))
    chk("stops[0].distance_km",    first.get("distance_km"))
    chk("stops[0].quality",        first.get("quality") if first.get("quality") is not None else None)
    chk("stops[0].is_critical",    first.get("is_critical") if first.get("is_critical") is not None else None)
    chk("stops[0].is_depot",       first.get("is_depot") if first.get("is_depot") is not None else None)
    # shelf_life_hours — must be non-null for DEL stops, null for DEPOT
    for st in stops:
        if not st.get("is_depot", True):
            chk(f"stops[{st['id']}].shelf_life_hours (DEL, non-null)", st.get("shelf_life_hours"))
            break
    for st in stops:
        if st.get("is_depot"):
            chk(f"stops[{st['id']}].shelf_life_hours (DEPOT, null)", st.get("shelf_life_hours"), expect_notnull=False)
            break

# ── Geometry → merged map polyline ────────────────────────────────────────
geo = data.get("geometry", [])
if not geo:
    print(f"{RED}✘{NC} MISSING  geometry[] is EMPTY")
    bad += 1
else:
    print(f"{GREEN}✔{NC} geometry[] = {len(geo)} points")
    ok += 1

print(f"\n  Fields OK: {ok}  |  Missing: {bad}")
sys.exit(1 if bad > 0 else 0)
PYEOF

PYTHON_EXIT_CODE=$?
while IFS= read -r line; do echo -e "  $line" >&2; done < /tmp/biopath_field_check.log

if [[ $PYTHON_EXIT_CODE -eq 0 ]]; then
  pass "Frontend fields OK: summary, stops[].eta, stops[].shelf_life_hours, geometry"
else
  fail "One or more frontend fields missing — rebuild go-api: sudo docker compose up -d --build go-api"
fi

# =============================================================================
echo -e "\n${BOLD}╔═══════════════════════════════════════════╗"
echo      "║              Test Summary                 ║"
printf   "║  ${GREEN}✔ PASS: %-3d${NC}    ${RED}✘ FAIL: %-3d${NC}              ║\n" $PASS $FAIL
echo -e  "╚═══════════════════════════════════════════╝${NC}"

if [[ $FAIL -gt 0 ]]; then
  echo -e "\n${YELLOW}Tip: If you see 401 errors, create an API key via the database${NC}"
  echo -e "${YELLOW}     or set SKIP_AUTH=true: ./test.sh --skip-auth${NC}"
  exit 1
fi
exit 0
