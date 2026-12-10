"""
evaluate_kyc_quality.py
========================
Loads the saved KYC quality model and runs a fresh evaluation pass,
printing metrics and re-generating report artefacts.
Run this any time you want to re-verify model performance.
"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import json, numpy as np, pandas as pd, joblib
from sklearn.metrics import classification_report, confusion_matrix, accuracy_score

DATA_PATH   = ROOT / "datasets" / "kyc_quality" / "kyc_quality_features.csv"
MODEL_PATH  = ROOT / "models" / "kyc_quality_model.joblib"
SCALER_PATH = ROOT / "models" / "kyc_quality_scaler.joblib"
REPORT_PATH = ROOT / "reports" / "kyc_quality_report.json"

FEATURE_COLS = [
    "laplacian_var","mean_brightness","brightness_std","edge_density",
    "aspect_ratio","noise_level","contrast_ratio","dark_pixel_ratio",
    "bright_pixel_ratio","border_crop_score",
]
LABEL_NAMES = ["clear","blurry","dark","cropped"]

df     = pd.read_csv(DATA_PATH)
X      = df[FEATURE_COLS].values.astype(np.float32)
y      = df["label"].values.astype(int)
scaler = joblib.load(SCALER_PATH)
model  = joblib.load(MODEL_PATH)
Xs     = scaler.transform(X)
preds  = model.predict(Xs)

print("=== KYC Quality Model Evaluation ===")
print(classification_report(y, preds, target_names=LABEL_NAMES))
print(f"Overall accuracy: {accuracy_score(y, preds):.4f}")
print("Confusion matrix:")
print(confusion_matrix(y, preds))

report = json.loads(REPORT_PATH.read_text())
print(f"\nSaved report summary:")
print(f"  Test accuracy  : {report.get('test_accuracy')}")
print(f"  Test F1 macro  : {report.get('test_f1_macro')}")
print(f"  Best params    : {report.get('best_params')}")
print("Limitations:")
for lim in report.get("limitations", []):
    print(f"  - {lim}")
