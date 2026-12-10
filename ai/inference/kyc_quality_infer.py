"""
kyc_quality_infer.py
=====================
Inference wrapper for the KYC document quality classifier.
Loads model once at module import; subsequent calls are fast.

Usage:
    from inference.kyc_quality_infer import predict_quality
    result = predict_quality(image_bytes_or_base64)
"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import numpy as np
import joblib
import pandas as pd
from preprocessing.kyc_image_preprocessor import extract_quality_features

# ── Load models once ──────────────────────────────────────────────────────────
_MODEL  = joblib.load(ROOT / "models" / "kyc_quality_model.joblib")
_SCALER = joblib.load(ROOT / "models" / "kyc_quality_scaler.joblib")

LABEL_NAMES = ["clear", "blurry", "dark", "cropped"]
LABEL_COLOUR = {
    "clear":   "green",
    "blurry":  "yellow",
    "dark":    "orange",
    "cropped": "red",
}
ISSUES = {
    "blurry":  "Document appears blurry or out of focus. Please re-upload a sharper image.",
    "dark":    "Document is too dark or poorly illuminated. Use better lighting and re-upload.",
    "cropped": "Document appears to be cropped or cut off. Ensure all corners are visible.",
    "clear":   None,
}

FEATURE_COLS = [
    "laplacian_var", "mean_brightness", "brightness_std",
    "edge_density", "aspect_ratio", "noise_level",
    "contrast_ratio", "dark_pixel_ratio", "bright_pixel_ratio",
    "border_crop_score",
]


def predict_quality(image_input) -> dict:
    """
    Predict the quality label of a KYC document image.

    Parameters
    ----------
    image_input : file path, bytes, or base64 string.

    Returns
    -------
    dict:
        label       : str   — "clear" | "blurry" | "dark" | "cropped"
        label_id    : int   — 0–3
        confidence  : float — probability of predicted class
        probabilities: dict  — per-class probabilities
        issue       : str | None — human-readable issue message
        colour      : str   — "green" | "yellow" | "orange" | "red"
        features    : dict  — extracted feature values (for transparency)
    """
    features = extract_quality_features(image_input)
    row      = pd.DataFrame([[features[c] for c in FEATURE_COLS]], columns=FEATURE_COLS)
    row_s    = _SCALER.transform(row)

    pred_id    = int(_MODEL.predict(row_s)[0])
    proba      = _MODEL.predict_proba(row_s)[0]
    label      = LABEL_NAMES[pred_id]
    confidence = float(proba[pred_id])

    return {
        "label":          label,
        "label_id":       pred_id,
        "confidence":     round(confidence, 4),
        "probabilities":  {LABEL_NAMES[i]: round(float(p), 4) for i, p in enumerate(proba)},
        "issue":          ISSUES[label],
        "colour":         LABEL_COLOUR[label],
        "features":       {k: round(float(v), 4) for k, v in features.items()},
        "model":          "RandomForestClassifier (locally trained, synthetic data)",
    }
