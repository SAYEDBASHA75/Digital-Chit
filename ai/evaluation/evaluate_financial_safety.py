"""
evaluate_financial_safety.py
=============================
Loads the saved financial safety model and re-evaluates on the full dataset.
"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import json, numpy as np, pandas as pd, joblib
from sklearn.metrics import classification_report, accuracy_score

DATA_PATH   = ROOT / "datasets" / "financial_safety" / "financial_features.csv"
MODEL_PATH  = ROOT / "models" / "financial_safety_model.joblib"
SCALER_PATH = ROOT / "models" / "financial_safety_scaler.joblib"
REPORT_PATH = ROOT / "reports" / "financial_safety_report.json"

FEATURE_COLS = [
    "monthly_income","monthly_expenses","existing_commitments",
    "contribution_amount","bid_discount","remaining_months",
    "disposable_income","debt_to_income_ratio",
    "expense_to_income_ratio","savings_buffer_months",
]
LABEL_NAMES = ["affordable","needs_financial_review","potential_financial_pressure"]

sys.path.insert(0, str(ROOT / "preprocessing"))
from financial_feature_engineer import preprocess_dataset

df     = preprocess_dataset(pd.read_csv(DATA_PATH))
X      = df[FEATURE_COLS].values.astype(np.float32)
y      = df["label"].values.astype(int)
scaler = joblib.load(SCALER_PATH)
model  = joblib.load(MODEL_PATH)
Xs     = scaler.transform(X)
preds  = model.predict(Xs)

print("=== Financial Safety Model Evaluation ===")
print(classification_report(y, preds, target_names=LABEL_NAMES))
print(f"Overall accuracy: {accuracy_score(y, preds):.4f}")
report = json.loads(REPORT_PATH.read_text())
print("\nDisclaimer:", report.get("disclaimer",""))
print("\nTop feature importances:")
for feat, imp in sorted(report.get("feature_importances",{}).items(), key=lambda x:-x[1])[:5]:
    print(f"  {feat}: {imp:.5f}")
