"""
financial_safety_infer.py
==========================
Inference wrapper for the Financial Safety Guardian model.
"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import numpy as np
import joblib
from preprocessing.financial_feature_engineer import (
    build_feature_vector, label_to_text, get_factor_explanation,
    LABEL_MAP, LABEL_COLOUR, FEATURE_COLS,
)

_MODEL  = joblib.load(ROOT / "models" / "financial_safety_model.joblib")
_SCALER = joblib.load(ROOT / "models" / "financial_safety_scaler.joblib")

# Pre-extract feature importances once
_IMPORTANCES = dict(zip(FEATURE_COLS, _MODEL.feature_importances_))

LABEL_MESSAGE = {
    "affordable": (
        "Based on the provided financial information, the proposed contribution "
        "and bid appear to be within a manageable range."
    ),
    "needs_financial_review": (
        "The proposed commitment is in a borderline range relative to the declared "
        "income and expenses. Consider discussing with a financial advisor."
    ),
    "potential_financial_pressure": (
        "The proposed contribution and bid may create significant financial pressure "
        "based on the declared income and expense profile. Please review before proceeding."
    ),
}


def predict_financial_safety(raw_input: dict) -> dict:
    """
    Assess financial affordability of a proposed chit contribution and bid.

    Parameters
    ----------
    raw_input : dict with keys:
        monthly_income, monthly_expenses, existing_commitments,
        contribution_amount, bid_discount, remaining_months.

    Returns
    -------
    dict:
        label             : str
        label_id          : int
        confidence        : float
        probabilities     : dict
        colour            : str  — "green" | "yellow" | "red"
        message           : str
        factors           : list[dict]  — top influencing factors
        derived_values    : dict        — computed ratios for display
        model             : str
        disclaimer        : str
    """
    fv         = build_feature_vector(raw_input)
    fv_scaled  = _SCALER.transform(fv)

    pred_id    = int(_MODEL.predict(fv_scaled)[0])
    proba      = _MODEL.predict_proba(fv_scaled)[0]
    label      = label_to_text(pred_id)
    confidence = float(proba[pred_id])

    feature_dict = fv.to_dict(orient="records")[0]
    factors      = get_factor_explanation(feature_dict, _IMPORTANCES)

    colour_map = {"affordable": "green", "needs_financial_review": "yellow",
                  "potential_financial_pressure": "red"}

    return {
        "label":         label,
        "label_id":      pred_id,
        "confidence":    round(confidence, 4),
        "probabilities": {
            "affordable":                   round(float(proba[0]), 4),
            "needs_financial_review":       round(float(proba[1]), 4),
            "potential_financial_pressure": round(float(proba[2]), 4),
        },
        "colour":        colour_map.get(label, "yellow"),
        "message":       LABEL_MESSAGE[label],
        "factors":       factors,
        "derived_values": {
            "disposable_income":        round(float(feature_dict["disposable_income"]), 2),
            "debt_to_income_ratio":     round(float(feature_dict["debt_to_income_ratio"]), 4),
            "expense_to_income_ratio":  round(float(feature_dict["expense_to_income_ratio"]), 4),
            "savings_buffer_months":    round(float(feature_dict["savings_buffer_months"]), 2),
        },
        "model":         "GradientBoostingClassifier (locally trained, synthetic data)",
        "disclaimer":    (
            "This assessment is an AI-assisted tool, NOT certified financial advice. "
            "Income and expense figures are self-declared. The platform must not "
            "automatically disqualify bids or penalise members based on this output."
        ),
    }
