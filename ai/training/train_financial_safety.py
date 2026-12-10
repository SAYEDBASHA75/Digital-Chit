"""
train_financial_safety.py
==========================
Trains a Gradient Boosting Classifier to assess the financial affordability
of a member's proposed chit contribution and bid.

Labels:
  0 — affordable
  1 — needs_financial_review
  2 — potential_financial_pressure

Output:
  models/financial_safety_model.joblib
  models/financial_safety_scaler.joblib
  reports/financial_safety_report.json
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import json
import numpy as np
import pandas as pd
import joblib
from sklearn.ensemble import GradientBoostingClassifier
from sklearn.preprocessing import StandardScaler
from sklearn.model_selection import train_test_split, StratifiedKFold, GridSearchCV
from sklearn.metrics import (
    classification_report, confusion_matrix, accuracy_score,
    precision_recall_fscore_support,
)
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns

RANDOM_STATE = 42
DATA_PATH    = ROOT / "datasets" / "financial_safety" / "financial_features.csv"
MODEL_DIR    = ROOT / "models"
REPORT_DIR   = ROOT / "reports"
MODEL_DIR.mkdir(exist_ok=True)
REPORT_DIR.mkdir(exist_ok=True)

FEATURE_COLS = [
    "monthly_income", "monthly_expenses", "existing_commitments",
    "contribution_amount", "bid_discount", "remaining_months",
    "disposable_income", "debt_to_income_ratio",
    "expense_to_income_ratio", "savings_buffer_months",
]
LABEL_NAMES = ["affordable", "needs_financial_review", "potential_financial_pressure"]

# ── Load & Split ─────────────────────────────────────────────────────────────
print("[Financial Safety] Loading dataset …")
df = pd.read_csv(DATA_PATH)

# Apply preprocessing (compute derived features if needed)
sys.path.insert(0, str(ROOT / "preprocessing"))
from financial_feature_engineer import preprocess_dataset
df = preprocess_dataset(df)

X = df[FEATURE_COLS].values.astype(np.float32)
y = df["label"].values.astype(int)

X_tmp,  X_test,  y_tmp,  y_test  = train_test_split(X, y, test_size=0.15, random_state=RANDOM_STATE, stratify=y)
X_train, X_val,  y_train, y_val  = train_test_split(X_tmp, y_tmp, test_size=0.176, random_state=RANDOM_STATE, stratify=y_tmp)
print(f"  Train: {len(X_train)}  Val: {len(X_val)}  Test: {len(X_test)}")

# ── Scale ─────────────────────────────────────────────────────────────────────
scaler    = StandardScaler()
X_train_s = scaler.fit_transform(X_train)
X_val_s   = scaler.transform(X_val)
X_test_s  = scaler.transform(X_test)

# ── Grid Search ───────────────────────────────────────────────────────────────
print("[Financial Safety] Running grid search for GBC …")
param_grid = {
    "n_estimators":    [150, 250],
    "max_depth":       [3, 5],
    "learning_rate":   [0.05, 0.10],
    "subsample":       [0.8, 1.0],
}
cv   = StratifiedKFold(n_splits=5, shuffle=True, random_state=RANDOM_STATE)
base = GradientBoostingClassifier(random_state=RANDOM_STATE)
gs   = GridSearchCV(base, param_grid, cv=cv, scoring="f1_macro", n_jobs=-1, verbose=0)
gs.fit(X_train_s, y_train)
model = gs.best_estimator_
print(f"  Best GBC params: {gs.best_params_}  |  CV F1-macro: {gs.best_score_:.4f}")

# ── Validation ────────────────────────────────────────────────────────────────
val_preds = model.predict(X_val_s)
val_acc   = accuracy_score(y_val, val_preds)
print(f"  Val accuracy: {val_acc:.4f}")

# ── Test Evaluation ───────────────────────────────────────────────────────────
print("[Financial Safety] Evaluating on test set …")
test_preds = model.predict(X_test_s)
test_acc   = accuracy_score(y_test, test_preds)
p, r, f1, _ = precision_recall_fscore_support(y_test, test_preds, average="macro")
cm           = confusion_matrix(y_test, test_preds)
report_text  = classification_report(y_test, test_preds, target_names=LABEL_NAMES)
print(report_text)
print(f"  Test Accuracy: {test_acc:.4f}  Precision: {p:.4f}  Recall: {r:.4f}  F1: {f1:.4f}")

# ── Save ──────────────────────────────────────────────────────────────────────
joblib.dump(model,  MODEL_DIR / "financial_safety_model.joblib")
joblib.dump(scaler, MODEL_DIR / "financial_safety_scaler.joblib")
print(f"[Financial Safety] Model  -> {MODEL_DIR / 'financial_safety_model.joblib'}")
print(f"[Financial Safety] Scaler -> {MODEL_DIR / 'financial_safety_scaler.joblib'}")

# ── Feature Importance ────────────────────────────────────────────────────────
importances = dict(zip(FEATURE_COLS, model.feature_importances_))
fi_path     = REPORT_DIR / "financial_safety_feature_importance.png"
fig, ax     = plt.subplots(figsize=(10, 4))
si = sorted(importances.items(), key=lambda x: x[1], reverse=True)
ax.bar([x[0] for x in si], [x[1] for x in si], color="#2ecc71")
ax.set_title("Financial Safety — Feature Importances (GBC)")
ax.set_ylabel("Importance")
plt.xticks(rotation=35, ha="right")
fig.tight_layout()
fig.savefig(fi_path, dpi=120)
plt.close(fig)

# ── Confusion Matrix ──────────────────────────────────────────────────────────
fig2, ax2 = plt.subplots(figsize=(6, 5))
sns.heatmap(cm, annot=True, fmt="d", cmap="Greens",
            xticklabels=LABEL_NAMES, yticklabels=LABEL_NAMES, ax=ax2)
ax2.set_xlabel("Predicted"); ax2.set_ylabel("Actual")
ax2.set_title("Financial Safety — Confusion Matrix (Test Set)")
fig2.tight_layout()
fig2.savefig(REPORT_DIR / "financial_safety_confusion_matrix.png", dpi=120)
plt.close(fig2)

# ── JSON Report ───────────────────────────────────────────────────────────────
report = {
    "model":           "GradientBoostingClassifier",
    "task":            "Member Financial Affordability Assessment",
    "dataset":         "SYNTHETIC — financial_features.csv",
    "n_train":         int(len(X_train)),
    "n_val":           int(len(X_val)),
    "n_test":          int(len(X_test)),
    "best_params":     gs.best_params_,
    "cv_f1_macro":     round(float(gs.best_score_), 4),
    "test_accuracy":   round(float(test_acc), 4),
    "test_precision":  round(float(p), 4),
    "test_recall":     round(float(r), 4),
    "test_f1_macro":   round(float(f1), 4),
    "confusion_matrix": cm.tolist(),
    "classification_report": report_text,
    "feature_importances": {k: round(float(v), 5) for k, v in importances.items()},
    "disclaimer": (
        "This model is a financial aid tool, NOT certified financial advice. "
        "Predictions reflect statistical patterns in synthetic training data. "
        "Members should consult a financial advisor for personalised guidance. "
        "The platform must not use this model to automatically disqualify bids."
    ),
    "limitations": [
        "Trained on synthetic Indian middle-income demographic distributions.",
        "Does not account for seasonal income variation or asset values.",
        "Income and expense figures are self-declared — no verification.",
        "Requires periodic re-training as economic conditions change.",
    ],
}
rp = REPORT_DIR / "financial_safety_report.json"
rp.write_text(json.dumps(report, indent=2))
print(f"[Financial Safety] Report -> {rp}")
print("[Financial Safety] Training complete.")
