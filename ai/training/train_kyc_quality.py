"""
train_kyc_quality.py
=====================
Trains a Random Forest classifier to detect document image quality issues.

Classes: 0=clear, 1=blurry, 2=dark, 3=cropped

Steps:
  1. Load synthetic dataset
  2. Preprocess & split (70/15/15 train/val/test)
  3. Train Random Forest with class-weight balancing
  4. Evaluate on val set during training (GridSearchCV)
  5. Final evaluation on held-out test set
  6. Save model + scaler to ai/models/
  7. Print evaluation report
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import numpy as np
import pandas as pd
import joblib
import json
from sklearn.ensemble import RandomForestClassifier
from sklearn.preprocessing import StandardScaler
from sklearn.model_selection import train_test_split, GridSearchCV, StratifiedKFold
from sklearn.metrics import (
    classification_report, confusion_matrix, accuracy_score,
    precision_recall_fscore_support,
)
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import seaborn as sns

# ── Paths ────────────────────────────────────────────────────────────────────
DATA_PATH   = ROOT / "datasets" / "kyc_quality" / "kyc_quality_features.csv"
MODEL_PATH  = ROOT / "models" / "kyc_quality_model.joblib"
SCALER_PATH = ROOT / "models" / "kyc_quality_scaler.joblib"
REPORT_DIR  = ROOT / "reports"
REPORT_DIR.mkdir(exist_ok=True)

FEATURE_COLS = [
    "laplacian_var", "mean_brightness", "brightness_std",
    "edge_density", "aspect_ratio", "noise_level",
    "contrast_ratio", "dark_pixel_ratio", "bright_pixel_ratio",
    "border_crop_score",
]
LABEL_NAMES = ["clear", "blurry", "dark", "cropped"]

# ── Load & Split ─────────────────────────────────────────────────────────────
print("[KYC Quality] Loading dataset …")
df = pd.read_csv(DATA_PATH)
X  = df[FEATURE_COLS].values.astype(np.float32)
y  = df["label"].values.astype(int)

X_tmp,  X_test,  y_tmp,  y_test  = train_test_split(X, y, test_size=0.15, random_state=42, stratify=y)
X_train, X_val,  y_train, y_val  = train_test_split(X_tmp, y_tmp, test_size=0.176, random_state=42, stratify=y_tmp)
# 0.176 × 0.85 ≈ 0.15 of original -> 70/15/15 split

print(f"  Train: {len(X_train)}  Val: {len(X_val)}  Test: {len(X_test)}")

# ── Scale ─────────────────────────────────────────────────────────────────────
scaler = StandardScaler()
X_train_s = scaler.fit_transform(X_train)
X_val_s   = scaler.transform(X_val)
X_test_s  = scaler.transform(X_test)

# ── Hyperparameter Search ─────────────────────────────────────────────────────
print("[KYC Quality] Running grid search …")
param_grid = {
    "n_estimators":      [100, 200],
    "max_depth":         [None, 15, 25],
    "min_samples_split": [2, 5],
}
cv   = StratifiedKFold(n_splits=5, shuffle=True, random_state=42)
base = RandomForestClassifier(class_weight="balanced", random_state=42, n_jobs=-1)
gs   = GridSearchCV(base, param_grid, cv=cv, scoring="f1_macro", n_jobs=-1, verbose=0)
gs.fit(X_train_s, y_train)
print(f"  Best params: {gs.best_params_}  |  CV F1-macro: {gs.best_score_:.4f}")

# ── Final Model ───────────────────────────────────────────────────────────────
model = gs.best_estimator_

# Validate on val set
val_preds = model.predict(X_val_s)
val_acc   = accuracy_score(y_val, val_preds)
print(f"  Val accuracy: {val_acc:.4f}")

# ── Test Evaluation ───────────────────────────────────────────────────────────
print("[KYC Quality] Final evaluation on test set …")
test_preds = model.predict(X_test_s)
test_acc   = accuracy_score(y_test, test_preds)
p, r, f1, _ = precision_recall_fscore_support(y_test, test_preds, average="macro")
cm          = confusion_matrix(y_test, test_preds)

report_text = classification_report(y_test, test_preds, target_names=LABEL_NAMES)
print(report_text)
print(f"  Test Accuracy: {test_acc:.4f}  Precision: {p:.4f}  Recall: {r:.4f}  F1: {f1:.4f}")

# ── Save Model & Scaler ───────────────────────────────────────────────────────
ROOT.joinpath("models").mkdir(exist_ok=True)
joblib.dump(model,  MODEL_PATH)
joblib.dump(scaler, SCALER_PATH)
print(f"[KYC Quality] Model  -> {MODEL_PATH}")
print(f"[KYC Quality] Scaler -> {SCALER_PATH}")

# ── Confusion Matrix Plot ─────────────────────────────────────────────────────
fig, ax = plt.subplots(figsize=(6, 5))
sns.heatmap(cm, annot=True, fmt="d", cmap="Blues",
            xticklabels=LABEL_NAMES, yticklabels=LABEL_NAMES, ax=ax)
ax.set_xlabel("Predicted")
ax.set_ylabel("Actual")
ax.set_title("KYC Quality Model — Confusion Matrix (Test Set)")
fig.tight_layout()
cm_path = REPORT_DIR / "kyc_quality_confusion_matrix.png"
fig.savefig(cm_path, dpi=120)
plt.close(fig)
print(f"[KYC Quality] Confusion matrix -> {cm_path}")

# ── Feature Importance ────────────────────────────────────────────────────────
importances = dict(zip(FEATURE_COLS, model.feature_importances_))
fig2, ax2 = plt.subplots(figsize=(8, 4))
sorted_imp = sorted(importances.items(), key=lambda x: x[1], reverse=True)
ax2.bar([x[0] for x in sorted_imp], [x[1] for x in sorted_imp], color="#4f86c6")
ax2.set_title("KYC Quality Model — Feature Importances")
ax2.set_ylabel("Importance")
plt.xticks(rotation=30, ha="right")
fig2.tight_layout()
fi_path = REPORT_DIR / "kyc_quality_feature_importance.png"
fig2.savefig(fi_path, dpi=120)
plt.close(fig2)

# ── JSON Report ───────────────────────────────────────────────────────────────
report = {
    "model":          "RandomForestClassifier",
    "task":           "KYC Document Quality Classification",
    "dataset":        "SYNTHETIC — kyc_quality_features.csv",
    "n_train":        int(len(X_train)),
    "n_val":          int(len(X_val)),
    "n_test":         int(len(X_test)),
    "best_params":    gs.best_params_,
    "cv_f1_macro":    round(float(gs.best_score_), 4),
    "test_accuracy":  round(float(test_acc), 4),
    "test_precision": round(float(p), 4),
    "test_recall":    round(float(r), 4),
    "test_f1_macro":  round(float(f1), 4),
    "confusion_matrix": cm.tolist(),
    "classification_report": report_text,
    "feature_importances": {k: round(float(v), 5) for k, v in importances.items()},
    "limitations": [
        "Trained on synthetic feature distributions, not real scanned documents.",
        "Real-world performance may differ — especially for unusual document types.",
        "Requires re-training or fine-tuning on a real labelled document set.",
        "ELA tampering model and OCR consistency are separate modules.",
    ],
}
rp = REPORT_DIR / "kyc_quality_report.json"
rp.write_text(json.dumps(report, indent=2))
print(f"[KYC Quality] Report -> {rp}")
print("[KYC Quality] Training complete.")
