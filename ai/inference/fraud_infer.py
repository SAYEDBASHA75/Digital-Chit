"""
fraud_infer.py
==============
Inference wrapper for chit fund fraud detection.
Combines Random Forest classifier (label) + Isolation Forest (anomaly score).

Ethical note: Predictions are advisory. No member should be automatically
suspended, penalised, or publicly accused based on model output alone.
"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import numpy as np
import joblib
import pandas as pd
from preprocessing.fraud_feature_engineer import build_feature_vector, label_to_text, FEATURE_COLS

_RF_MODEL = joblib.load(ROOT / "models" / "fraud_rf_model.joblib")
_IF_MODEL = joblib.load(ROOT / "models" / "fraud_iforest_model.joblib")
_SCALER   = joblib.load(ROOT / "models" / "fraud_scaler.joblib")

LABEL_COLOUR = {
    "normal":               "green",
    "suspicious":           "yellow",
    "high_priority_review": "red",
}
LABEL_MESSAGE = {
    "normal": "No unusual patterns detected in bidding or payment activity.",
    "suspicious": (
        "Some unusual patterns have been detected. This flag is for administrator "
        "review only and does not constitute evidence of fraud."
    ),
    "high_priority_review": (
        "Multiple high-risk patterns detected. An administrator should review "
        "this member's recent activity. This is not an accusation of fraud."
    ),
}


def predict_fraud(raw_input: dict) -> dict:
    """
    Predict fraud risk level for a member's bid/contribution activity.

    Parameters
    ----------
    raw_input : dict with keys described in fraud_feature_engineer.py.
                Minimum required: monthly_contribution, bid_amount, group_avg_bid.

    Returns
    -------
    dict:
        label             : str   — "normal" | "suspicious" | "high_priority_review"
        label_id          : int   — 0, 1, or 2
        confidence        : float — RF probability for predicted class
        probabilities     : dict  — per-class probabilities
        anomaly_score     : float — Isolation Forest anomaly score [0,1]
        colour            : str   — "green" | "yellow" | "red"
        message           : str   — human-readable note
        feature_values    : dict  — input features used (for transparency)
        model             : str
    """
    fv        = build_feature_vector(raw_input)
    fv_scaled = _SCALER.transform(fv)

    # Random Forest classification
    pred_id    = int(_RF_MODEL.predict(fv_scaled)[0])
    proba      = _RF_MODEL.predict_proba(fv_scaled)[0]
    label      = label_to_text(pred_id)
    confidence = float(proba[pred_id])

    # Isolation Forest anomaly score
    if_score_raw   = float(_IF_MODEL.score_samples(fv_scaled)[0])
    anomaly_score  = float(np.clip(0.5 - if_score_raw, 0, 1))

    return {
        "label":          label,
        "label_id":       pred_id,
        "confidence":     round(confidence, 4),
        "probabilities":  {
            "normal":               round(float(proba[0]), 4),
            "suspicious":           round(float(proba[1]), 4),
            "high_priority_review": round(float(proba[2]), 4),
        },
        "anomaly_score":  round(anomaly_score, 4),
        "colour":         LABEL_COLOUR[label],
        "message":        LABEL_MESSAGE[label],
        "feature_values": {k: round(float(v), 4) for k, v in
                           zip(FEATURE_COLS, fv.values[0])},
        "model":          "RandomForestClassifier + IsolationForest (locally trained, synthetic data)",
        "ethical_note":   (
            "AI fraud flags are advisory only. No action should be taken "
            "against a member solely on the basis of this prediction."
        ),
    }
