"""
train_fraud_detection.py
=========================
Trains two complementary fraud detection models:
  1. Isolation Forest  — unsupervised anomaly detector (no labels needed in prod)
  2. Random Forest     — supervised classifier (uses labelled synthetic data)

The supervised model is used for the final prediction label.
The Isolation Forest anomaly score is included as an extra signal in the output.

Labels: 0=normal, 1=suspicious, 2=high_priority_review

Output:
  models/fraud_rf_model.joblib
  models/fraud_iforest_model.joblib
  models/fraud_scaler.joblib
  reports/fraud_detection_report.json
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import json
import numpy as np
import pandas as pd
import joblib
from sklearn.ensemble import RandomForestClassifier, IsolationForest
from sklearn.preprocessing import StandardScaler
from sklearn.model_selection import train_test_split, StratifiedKFold, GridSearchCV
from sklearn.metrics import (
    classification_report, confusion_matrix, accuracy_score,
    precision_recall_fscore_support,
)
from imblearn.over_sampling import SMOTE
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns

RANDOM_STATE = 42
DATA_PATH    = ROOT / "datasets" / "fraud_detection" / "fraud_features.csv"
MODEL_DIR    = ROOT / "models"
REPORT_DIR   = ROOT / "reports"
MODEL_DIR.mkdir(exist_ok=True)
REPORT_DIR.mkdir(exist_ok=True)

FEATURE_COLS = [
    "monthly_contribution", "bid_amount", "bid_deviation_pct",
    "bids_this_month", "total_bids_lifetime", "months_since_last_win",
    "contribution_gap_months", "late_payment_ratio", "avg_days_late",
    "bid_timing_hour", "unique_bid_partners", "same_hour_bids_in_group",
    "account_age_months", "kyc_verified",
]
LABEL_NAMES = ["normal", "suspicious", "high_priority_review"]

# ── Load & Split ─────────────────────────────────────────────────────────────
print("[Fraud Detection] Loading dataset …")
df = pd.read_csv(DATA_PATH)
X  = df[FEATURE_COLS].values.astype(np.float32)
y  = df["label"].values.astype(int)

X_tmp,  X_test,  y_tmp,  y_test  = train_test_split(X, y, test_size=0.15, random_state=RANDOM_STATE, stratify=y)
X_train, X_val,  y_train, y_val  = train_test_split(X_tmp, y_tmp, test_size=0.176, random_state=RANDOM_STATE, stratify=y_tmp)
print(f"  Train: {len(X_train)}  Val: {len(X_val)}  Test: {len(X_test)}")

# ── Scale ─────────────────────────────────────────────────────────────────────
scaler    = StandardScaler()
X_train_s = scaler.fit_transform(X_train)
X_val_s   = scaler.transform(X_val)
X_test_s  = scaler.transform(X_test)

# ── SMOTE to balance minority classes ────────────────────────────────────────
print("[Fraud Detection] Applying SMOTE for class balance …")
sm            = SMOTE(random_state=RANDOM_STATE, k_neighbors=5)
X_train_res, y_train_res = sm.fit_resample(X_train_s, y_train)
print(f"  After SMOTE: {dict(zip(*np.unique(y_train_res, return_counts=True)))}")

# ── Random Forest with Grid Search ───────────────────────────────────────────
print("[Fraud Detection] Grid search for Random Forest …")
param_grid = {
    "n_estimators":      [200, 300],
    "max_depth":         [None, 20],
    "min_samples_split": [2, 4],
    "max_features":      ["sqrt", "log2"],
}
cv   = StratifiedKFold(n_splits=5, shuffle=True, random_state=RANDOM_STATE)
base = RandomForestClassifier(class_weight="balanced", random_state=RANDOM_STATE, n_jobs=-1)
gs   = GridSearchCV(base, param_grid, cv=cv, scoring="f1_macro", n_jobs=-1, verbose=0)
gs.fit(X_train_res, y_train_res)
rf_model = gs.best_estimator_
print(f"  Best RF params: {gs.best_params_}  |  CV F1-macro: {gs.best_score_:.4f}")

# ── Isolation Forest (trained on NORMAL samples only) ────────────────────────
print("[Fraud Detection] Training Isolation Forest on normal samples …")
X_normal = X_train_s[y_train == 0]
iforest  = IsolationForest(
    n_estimators=200, contamination=0.10,
    random_state=RANDOM_STATE, n_jobs=-1,
)
iforest.fit(X_normal)

# ── Evaluate RF ───────────────────────────────────────────────────────────────
print("[Fraud Detection] Evaluating on test set …")
test_preds = rf_model.predict(X_test_s)
test_acc   = accuracy_score(y_test, test_preds)
p, r, f1, _ = precision_recall_fscore_support(y_test, test_preds, average="macro")
cm           = confusion_matrix(y_test, test_preds)
report_text  = classification_report(y_test, test_preds, target_names=LABEL_NAMES)
print(report_text)
print(f"  Test Accuracy: {test_acc:.4f}  Precision: {p:.4f}  Recall: {r:.4f}  F1: {f1:.4f}")

# ── Save ──────────────────────────────────────────────────────────────────────
joblib.dump(rf_model,  MODEL_DIR / "fraud_rf_model.joblib")
joblib.dump(iforest,   MODEL_DIR / "fraud_iforest_model.joblib")
joblib.dump(scaler,    MODEL_DIR / "fraud_scaler.joblib")
print(f"[Fraud Detection] Models saved to {MODEL_DIR}")

# ── Confusion Matrix Plot ─────────────────────────────────────────────────────
fig, ax = plt.subplots(figsize=(6, 5))
sns.heatmap(cm, annot=True, fmt="d", cmap="Oranges",
            xticklabels=LABEL_NAMES, yticklabels=LABEL_NAMES, ax=ax)
ax.set_xlabel("Predicted"); ax.set_ylabel("Actual")
ax.set_title("Fraud Detection — Confusion Matrix (Test Set)")
fig.tight_layout()
fig.savefig(REPORT_DIR / "fraud_confusion_matrix.png", dpi=120)
plt.close(fig)

# ── Feature Importance ────────────────────────────────────────────────────────
importances = dict(zip(FEATURE_COLS, rf_model.feature_importances_))
fig2, ax2   = plt.subplots(figsize=(10, 4))
si = sorted(importances.items(), key=lambda x: x[1], reverse=True)
ax2.bar([x[0] for x in si], [x[1] for x in si], color="#e07b39")
ax2.set_title("Fraud Detection — Feature Importances")
ax2.set_ylabel("Importance")
plt.xticks(rotation=35, ha="right")
fig2.tight_layout()
fig2.savefig(REPORT_DIR / "fraud_feature_importance.png", dpi=120)
plt.close(fig2)

# ── JSON Report ───────────────────────────────────────────────────────────────
report = {
    "models": {
        "primary":    "RandomForestClassifier (supervised, 3-class)",
        "secondary":  "IsolationForest (unsupervised, anomaly score)",
    },
    "task":           "Chit Fund Bid and Contribution Fraud Detection",
    "dataset":        "SYNTHETIC — fraud_features.csv",
    "n_train":        int(len(X_train)),
    "n_val":          int(len(X_val)),
    "n_test":         int(len(X_test)),
    "best_rf_params": gs.best_params_,
    "cv_f1_macro":    round(float(gs.best_score_), 4),
    "test_accuracy":  round(float(test_acc), 4),
    "test_precision": round(float(p), 4),
    "test_recall":    round(float(r), 4),
    "test_f1_macro":  round(float(f1), 4),
    "confusion_matrix": cm.tolist(),
    "classification_report": report_text,
    "feature_importances": {k: round(float(v), 5) for k, v in importances.items()},
    "ethical_note": (
        "Model predictions are advisory only. Members must NOT be automatically "
        "suspended, penalised, or publicly accused based on model output alone. "
        "All 'suspicious' or 'high_priority_review' flags require human review."
    ),
    "limitations": [
        "Trained on synthetic data — real fraud patterns may differ.",
        "Coordinated bidding detection relies on same-hour bid counts, which is a proxy.",
        "Class imbalance handled with SMOTE — may over-represent minority patterns.",
        "Requires periodic re-training as group size and composition change.",
    ],
}
rp = REPORT_DIR / "fraud_detection_report.json"
rp.write_text(json.dumps(report, indent=2))
print(f"[Fraud Detection] Report -> {rp}")
print("[Fraud Detection] Training complete.")
