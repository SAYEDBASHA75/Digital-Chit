"""
train_kyc_tampering.py
=======================
Trains an Isolation Forest anomaly detector on Error Level Analysis (ELA)
features to flag potentially tampered KYC documents.

Approach:
  - Genuine documents (clean JPEG saves) produce low, uniform ELA amplitudes.
  - Tampered regions (pasted/edited areas) tend to produce high, localised ELA.
  - We train an Isolation Forest on ELA feature distributions from synthetic
    genuine images and use it to flag anomalies at inference time.

IMPORTANT:
  This model provides an ANOMALY SCORE, not a definitive verdict.
  Results must be reviewed by a human administrator.
  The model never conclusively authenticates government identity documents.

Output:
  models/kyc_tampering_model.joblib
  models/kyc_tampering_scaler.joblib
  reports/kyc_tampering_report.json
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import json
import numpy as np
import pandas as pd
import joblib
from sklearn.ensemble import IsolationForest
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import classification_report, confusion_matrix
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns

RANDOM_STATE = 42
MODEL_DIR    = ROOT / "models"
REPORT_DIR   = ROOT / "reports"
MODEL_DIR.mkdir(exist_ok=True)
REPORT_DIR.mkdir(exist_ok=True)

MODEL_PATH  = MODEL_DIR / "kyc_tampering_model.joblib"
SCALER_PATH = MODEL_DIR / "kyc_tampering_scaler.joblib"

# ELA feature columns (must match kyc_image_preprocessor.extract_ela_features)
ELA_FEATURES = [
    "ela_mean", "ela_std", "ela_max", "ela_p95",
    "ela_high_ratio", "ela_region_std", "ela_region_max", "ela_region_range",
]

# ── Generate Synthetic ELA Feature Dataset ────────────────────────────────────
print("[KYC Tampering] Generating synthetic ELA dataset …")
rng = np.random.default_rng(RANDOM_STATE)

N_GENUINE   = 1200
N_TAMPERED  = 300   # used ONLY for threshold calibration / evaluation

def gen_genuine(n):
    """Genuine docs: low mean ELA, uniform across regions."""
    return pd.DataFrame({
        "ela_mean":         rng.normal(4.5,  1.5, n).clip(0.5, 15),
        "ela_std":          rng.normal(3.0,  1.0, n).clip(0.5, 10),
        "ela_max":          rng.normal(18,   6,   n).clip(5,   60),
        "ela_p95":          rng.normal(10,   3,   n).clip(2,   30),
        "ela_high_ratio":   rng.normal(0.03, 0.02, n).clip(0, 0.15),
        "ela_region_std":   rng.normal(1.5,  0.6, n).clip(0.1, 6),
        "ela_region_max":   rng.normal(6.0,  2.0, n).clip(1,   20),
        "ela_region_range": rng.normal(4.0,  1.5, n).clip(0.5, 15),
        "label": 0,
    })

def gen_tampered(n):
    """Tampered docs: high localised ELA spikes, high region variance."""
    return pd.DataFrame({
        "ela_mean":         rng.normal(14,   5,   n).clip(5,   50),
        "ela_std":          rng.normal(10,   4,   n).clip(3,   30),
        "ela_max":          rng.normal(55,   15,  n).clip(20, 200),
        "ela_p95":          rng.normal(32,   10,  n).clip(10,  90),
        "ela_high_ratio":   rng.normal(0.22, 0.08, n).clip(0.05, 0.60),
        "ela_region_std":   rng.normal(8.0,  3.0, n).clip(2,   25),
        "ela_region_max":   rng.normal(22,   8,   n).clip(8,   70),
        "ela_region_range": rng.normal(18,   6,   n).clip(4,   60),
        "label": 1,
    })

df_genuine  = gen_genuine(N_GENUINE)
df_tampered = gen_tampered(N_TAMPERED)
df_all      = pd.concat([df_genuine, df_tampered], ignore_index=True)

X_genuine   = df_genuine[ELA_FEATURES].values.astype(np.float32)
X_tampered  = df_tampered[ELA_FEATURES].values.astype(np.float32)
X_all       = df_all[ELA_FEATURES].values.astype(np.float32)
y_all       = df_all["label"].values

# ── Scale ─────────────────────────────────────────────────────────────────────
scaler    = StandardScaler()
X_gen_s   = scaler.fit_transform(X_genuine)
X_all_s   = scaler.transform(X_all)

# ── Train Isolation Forest on GENUINE samples only ───────────────────────────
# contamination = estimated fraction of anomalies expected in real traffic
print("[KYC Tampering] Training Isolation Forest …")
iforest = IsolationForest(
    n_estimators=200,
    max_samples="auto",
    contamination=0.05,       # expect ~5% tampered in real KYC queue
    random_state=RANDOM_STATE,
    n_jobs=-1,
)
iforest.fit(X_gen_s)

# ── Evaluate using combined set ───────────────────────────────────────────────
# IsolationForest returns: 1 = inlier (genuine), -1 = outlier (tampered)
raw_preds = iforest.predict(X_all_s)
preds     = np.where(raw_preds == -1, 1, 0)   # 1=tampered, 0=genuine
scores    = -iforest.score_samples(X_all_s)   # higher = more anomalous

report_text = classification_report(y_all, preds, target_names=["genuine", "tampered"])
cm          = confusion_matrix(y_all, preds)
print(report_text)

# ── Save ──────────────────────────────────────────────────────────────────────
joblib.dump(iforest, MODEL_PATH)
joblib.dump(scaler,  SCALER_PATH)
print(f"[KYC Tampering] Model  -> {MODEL_PATH}")
print(f"[KYC Tampering] Scaler -> {SCALER_PATH}")

# ── Confusion Matrix ──────────────────────────────────────────────────────────
fig, ax = plt.subplots(figsize=(5, 4))
sns.heatmap(cm, annot=True, fmt="d", cmap="Reds",
            xticklabels=["genuine", "tampered"],
            yticklabels=["genuine", "tampered"], ax=ax)
ax.set_xlabel("Predicted"); ax.set_ylabel("Actual")
ax.set_title("KYC Tampering Detector — Confusion Matrix")
fig.tight_layout()
cm_path = REPORT_DIR / "kyc_tampering_confusion_matrix.png"
fig.savefig(cm_path, dpi=120)
plt.close(fig)

# ── Score Distribution Plot ───────────────────────────────────────────────────
fig2, ax2 = plt.subplots(figsize=(8, 4))
ax2.hist(scores[y_all == 0], bins=40, alpha=0.7, label="Genuine", color="steelblue")
ax2.hist(scores[y_all == 1], bins=40, alpha=0.7, label="Tampered", color="tomato")
ax2.set_xlabel("Anomaly Score (higher = more suspicious)")
ax2.set_ylabel("Count")
ax2.set_title("KYC Tampering — Anomaly Score Distribution")
ax2.legend()
fig2.tight_layout()
dist_path = REPORT_DIR / "kyc_tampering_score_distribution.png"
fig2.savefig(dist_path, dpi=120)
plt.close(fig2)

# ── JSON Report ───────────────────────────────────────────────────────────────
tp = int(cm[1, 1]) if cm.shape == (2, 2) else 0
fp = int(cm[0, 1]) if cm.shape == (2, 2) else 0
fn = int(cm[1, 0]) if cm.shape == (2, 2) else 0
tn = int(cm[0, 0]) if cm.shape == (2, 2) else 0

report = {
    "model":          "IsolationForest (ELA features)",
    "task":           "KYC Document Tampering Detection",
    "approach":       "Unsupervised anomaly detection trained on genuine-only ELA features",
    "dataset":        "SYNTHETIC — ELA feature distributions",
    "n_genuine_train": N_GENUINE,
    "n_tampered_eval": N_TAMPERED,
    "contamination":  0.05,
    "confusion_matrix": {"TP": tp, "FP": fp, "FN": fn, "TN": tn},
    "classification_report": report_text,
    "limitations": [
        "IMPORTANT: This model provides a suspicion score, NOT a forensic verdict.",
        "Trained on synthetic ELA distributions — not real forged documents.",
        "ELA results are affected by JPEG compression level and image resizing.",
        "Must not be used as sole evidence to reject a KYC application.",
        "Human administrator review is mandatory for all flagged documents.",
        "Model does not authenticate government document holograms or security features.",
    ],
}
rp = REPORT_DIR / "kyc_tampering_report.json"
rp.write_text(json.dumps(report, indent=2))
print(f"[KYC Tampering] Report -> {rp}")
print("[KYC Tampering] Training complete.")
