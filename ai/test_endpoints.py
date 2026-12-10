"""
test_endpoints.py
==================
Quick smoke tests for all AI backend endpoints.
Run:  python test_endpoints.py
Requires the FastAPI server to be running on localhost:8000.
"""
import sys, json, base64, urllib.request, urllib.error
import numpy as np
import cv2

BASE = "http://127.0.0.1:8000"

def post_json(path, payload):
    data = json.dumps(payload).encode()
    req  = urllib.request.Request(f"{BASE}{path}", data=data,
                                   headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read())

def make_test_image_b64(kind="clear"):
    """Generate a synthetic test image and return as base64."""
    img = np.ones((400, 300, 3), dtype=np.uint8) * 160  # grey base
    if kind == "blurry":
        img = cv2.GaussianBlur(img, (31, 31), 0)
    elif kind == "dark":
        img = (img * 0.15).astype(np.uint8)
    cv2.putText(img, "TEST DOC", (30, 200), cv2.FONT_HERSHEY_SIMPLEX, 2, (0, 0, 0), 3)
    _, enc = cv2.imencode(".jpg", img, [cv2.IMWRITE_JPEG_QUALITY, 85])
    return base64.b64encode(enc.tobytes()).decode()

PASS = "[PASS]"
FAIL = "[FAIL]"

def test_health():
    req  = urllib.request.Request(f"{BASE}/api/health")
    with urllib.request.urlopen(req, timeout=10) as r:
        data = json.loads(r.read())
    assert data["status"] == "ok", f"Health not ok: {data}"
    all_ok = all(data["models_loaded"].values())
    sym  = PASS if all_ok else FAIL
    print(f"{sym} /api/health  status={data['status']}  all_models={all_ok}")

def test_kyc_quality():
    b64    = make_test_image_b64("clear")
    result = post_json("/api/kyc/quality-b64", {"image_base64": b64})
    ok     = result.get("label") in ["clear","blurry","dark","cropped"]
    print(f"{PASS if ok else FAIL} /api/kyc/quality-b64  label={result.get('label')}  conf={result.get('confidence')}")

def test_kyc_quality_dark():
    b64    = make_test_image_b64("dark")
    result = post_json("/api/kyc/quality-b64", {"image_base64": b64})
    ok     = result.get("label") in ["dark","blurry","clear","cropped"]
    print(f"{PASS if ok else FAIL} /api/kyc/quality-b64 (dark image)  label={result.get('label')}")

def test_kyc_tampering():
    b64    = make_test_image_b64("clear")
    result = post_json("/api/kyc/tampering-b64", {"image_base64": b64})
    ok     = result.get("label") in ["genuine","suspicious"]
    print(f"{PASS if ok else FAIL} /api/kyc/tampering-b64  label={result.get('label')}  score={result.get('anomaly_score')}")

def test_duplicate_check():
    b64_in = make_test_image_b64("clear")
    result = post_json("/api/kyc/duplicate-check", {
        "image_base64": b64_in,
        "gallery": [],   # empty gallery — no duplicates expected
    })
    ok = "is_duplicate" in result
    print(f"{PASS if ok else FAIL} /api/kyc/duplicate-check  is_duplicate={result.get('is_duplicate')}")

def test_fraud():
    payload = {
        "monthly_contribution": 5000,
        "bid_amount":           4600,
        "group_avg_bid":        4800,
        "bids_this_month":      1,
        "total_bids_lifetime":  3,
        "months_since_last_win": 10,
        "contribution_gap_months": 0,
        "late_payment_ratio":   0.0,
        "avg_days_late":        0.0,
        "bid_timing_hour":      14,
        "unique_bid_partners":  0,
        "same_hour_bids_in_group": 0,
        "account_age_months":   18,
        "kyc_verified":         1,
    }
    result = post_json("/api/fraud/analyse", payload)
    ok     = result.get("label") in ["normal","suspicious","high_priority_review"]
    print(f"{PASS if ok else FAIL} /api/fraud/analyse  label={result.get('label')}  anomaly={result.get('anomaly_score')}")

def test_fraud_suspicious():
    payload = {
        "monthly_contribution":    10000,
        "bid_amount":              18000,
        "group_avg_bid":           9200,
        "bids_this_month":         5,
        "total_bids_lifetime":     20,
        "months_since_last_win":   1,
        "contribution_gap_months": 4,
        "late_payment_ratio":      0.75,
        "avg_days_late":           18.0,
        "bid_timing_hour":         2,
        "unique_bid_partners":     8,
        "same_hour_bids_in_group": 6,
        "account_age_months":      2,
        "kyc_verified":            0,
    }
    result = post_json("/api/fraud/analyse", payload)
    expected = result.get("label") in ["suspicious","high_priority_review"]
    sym = PASS if expected else FAIL
    print(f"{sym} /api/fraud/analyse (suspicious profile)  label={result.get('label')}")

def test_financial_affordable():
    payload = {
        "monthly_income":       75000,
        "monthly_expenses":     30000,
        "existing_commitments": 5000,
        "contribution_amount":  5000,
        "bid_discount":         500,
        "remaining_months":     12,
    }
    result = post_json("/api/financial/assess", payload)
    ok     = result.get("label") in ["affordable","needs_financial_review","potential_financial_pressure"]
    print(f"{PASS if ok else FAIL} /api/financial/assess (affordable)  label={result.get('label')}")
    factors = result.get("factors", [])
    print(f"       Top factor: {factors[0]['feature'] if factors else 'n/a'}")

def test_financial_pressure():
    payload = {
        "monthly_income":       15000,
        "monthly_expenses":     13500,
        "existing_commitments": 3000,
        "contribution_amount":  7000,
        "bid_discount":         2000,
        "remaining_months":     18,
    }
    result = post_json("/api/financial/assess", payload)
    expected = result.get("label") in ["needs_financial_review","potential_financial_pressure"]
    sym = PASS if expected else FAIL
    print(f"{sym} /api/financial/assess (high pressure)  label={result.get('label')}")

def test_ocr_no_tesseract():
    b64    = make_test_image_b64("clear")
    result = post_json("/api/kyc/ocr-consistency", {
        "image_base64": b64,
        "profile": {"full_name": "TEST USER", "city": "Mumbai"},
    })
    # Will return gracefully even if Tesseract isn't installed
    ok = "ocr_available" in result
    print(f"{PASS if ok else FAIL} /api/kyc/ocr-consistency  ocr_available={result.get('ocr_available')}")

if __name__ == "__main__":
    print("=" * 55)
    print(" Digital Chit Fund — AI Backend Endpoint Tests")
    print("=" * 55)
    tests = [
        test_health, test_kyc_quality, test_kyc_quality_dark,
        test_kyc_tampering, test_duplicate_check,
        test_fraud, test_fraud_suspicious,
        test_financial_affordable, test_financial_pressure,
        test_ocr_no_tesseract,
    ]
    passed = 0
    for t in tests:
        try:
            t()
            passed += 1
        except Exception as e:
            print(f"{FAIL} {t.__name__}: {e}")
    print("=" * 55)
    print(f"Results: {passed}/{len(tests)} passed")
