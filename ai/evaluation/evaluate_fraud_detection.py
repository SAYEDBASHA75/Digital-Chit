"""
evaluate_fraud_detection.py
============================
Loads the saved fraud RF model and re-evaluates on the full dataset.
"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import json, numpy as np, pandas as pd, joblib
from sklearn.metrics import classification_report, confusion_matrix, accuracy_score

DATA_PATH   = ROOT / "datasets" / "fraud_detection" / "fraud_features.csv"
MODEL_PATH  = ROOT / "models" / "fraud_rf_model.joblib"
SCALER_PATH = ROOT / "models" / "fraud_scaler.joblib"
REPORT_PATH = ROOT / "reports" / "fraud_detection_report.json"

FEATURE_COLS = [
    "monthly_contribution","bid_amount","bid_deviation_pct","bids_this_month",
    "total_bids_lifetime","months_since_last_win","contribution_gap_months",
    "late_payment_ratio","avg_days_late","bid_timing_hour","unique_bid_partners",
    "same_hour_bids_in_group","account_age_months","kyc_verified",
]
LABEL_NAMES = ["normal","suspicious","high_priority_review"]

df     = pd.read_csv(DATA_PATH)
X      = df[FEATURE_COLS].values.astype(np.float32)
y      = df["label"].values.astype(int)
scaler = joblib.load(SCALER_PATH)
model  = joblib.load(MODEL_PATH)
Xs     = scaler.transform(X)
preds  = model.predict(Xs)

print("=== Fraud Detection Model Evaluation ===")
print(classification_report(y, preds, target_names=LABEL_NAMES))
print(f"Overall accuracy: {accuracy_score(y, preds):.4f}")
print("\nEthical note:")
report = json.loads(REPORT_PATH.read_text())
print(" ", report.get("ethical_note",""))
print("\nLimitations:")
for lim in report.get("limitations", []):
    print(f"  - {lim}")
