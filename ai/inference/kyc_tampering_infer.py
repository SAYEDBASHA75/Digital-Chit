"""
kyc_tampering_infer.py
=======================
Inference wrapper for KYC document tampering detection.
Uses Isolation Forest trained on ELA features.

IMPORTANT: The model returns a suspicion score, not a forensic verdict.
All flagged documents MUST be reviewed by a human administrator.
"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import numpy as np
import joblib
import pandas as pd
from preprocessing.kyc_image_preprocessor import extract_ela_features

_MODEL  = joblib.load(ROOT / "models" / "kyc_tampering_model.joblib")
_SCALER = joblib.load(ROOT / "models" / "kyc_tampering_scaler.joblib")

ELA_FEATURE_COLS = [
    "ela_mean", "ela_std", "ela_max", "ela_p95",
    "ela_high_ratio", "ela_region_std", "ela_region_max", "ela_region_range",
]

# Isolation Forest: score_samples returns lower values for anomalies.
# We negate it so "higher anomaly_score = more suspicious".
# Empirical threshold calibrated on synthetic data.
SUSPICIOUS_THRESHOLD = 0.60   # anomaly_score >= this -> suspicious


def predict_tampering(image_input) -> dict:
    """
    Assess whether a KYC document image shows signs of tampering.

    Parameters
    ----------
    image_input : file path, bytes, or base64 string.

    Returns
    -------
    dict:
        label          : "genuine" | "suspicious"
        anomaly_score  : float [0,1] — higher means more suspicious
        raw_decision   : int   — 1 (inlier) or -1 (outlier) from IsolationForest
        ela_features   : dict  — ELA values extracted from the image
        message        : str   — human-readable explanation
        model          : str
    """
    ela   = extract_ela_features(image_input)
    row   = pd.DataFrame([[ela[c] for c in ELA_FEATURE_COLS]], columns=ELA_FEATURE_COLS)
    row_s = _SCALER.transform(row)

    raw_decision   = int(_MODEL.predict(row_s)[0])
    score_raw      = float(_MODEL.score_samples(row_s)[0])
    # Normalise to [0,1]: score_raw is typically in [-0.5, 0.5]
    anomaly_score  = float(np.clip(0.5 - score_raw, 0, 1))
    label          = "suspicious" if anomaly_score >= SUSPICIOUS_THRESHOLD else "genuine"

    if label == "suspicious":
        message = (
            "The document shows potential signs of image alteration based on "
            "Error Level Analysis. This requires administrator review before "
            "approving the KYC submission. This is not a conclusive determination."
        )
    else:
        message = "No significant tampering indicators detected in ELA analysis."

    return {
        "label":         label,
        "anomaly_score": round(anomaly_score, 4),
        "raw_decision":  raw_decision,
        "ela_features":  {k: round(float(v), 4) for k, v in ela.items()},
        "message":       message,
        "model":         "IsolationForest on ELA features (locally trained, synthetic data)",
        "disclaimer":    (
            "This model provides a statistical suspicion score only. "
            "It cannot conclusively authenticate government identity documents. "
            "Human review is mandatory for all flagged documents."
        ),
    }
