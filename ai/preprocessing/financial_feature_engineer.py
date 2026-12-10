"""
financial_feature_engineer.py
==============================
Builds the feature vector for the Financial Safety Guardian model from raw
member-declared financial inputs.

Input (dict or form submission):
  - monthly_income         : float  — gross monthly income (INR)
  - monthly_expenses       : float  — fixed monthly outgoings
  - existing_commitments   : float  — existing EMIs, loans, etc.
  - contribution_amount    : float  — proposed monthly chit contribution
  - bid_discount           : float  — amount the member proposes to discount in bid
  - remaining_months       : int    — months remaining in the chit group

Derived features (computed here, not supplied by user):
  - disposable_income
  - debt_to_income_ratio
  - expense_to_income_ratio
  - savings_buffer_months

Output: 1-row DataFrame ready for model.predict()

Labels:
  0 — affordable
  1 — needs_financial_review
  2 — potential_financial_pressure
"""

import numpy as np
import pandas as pd

FEATURE_COLS = [
    "monthly_income",
    "monthly_expenses",
    "existing_commitments",
    "contribution_amount",
    "bid_discount",
    "remaining_months",
    "disposable_income",
    "debt_to_income_ratio",
    "expense_to_income_ratio",
    "savings_buffer_months",
]

LABEL_MAP = {
    0: "affordable",
    1: "needs_financial_review",
    2: "potential_financial_pressure",
}

LABEL_COLOUR = {
    "affordable":                   "green",
    "needs_financial_review":       "yellow",
    "potential_financial_pressure": "red",
}


def build_feature_vector(raw: dict) -> pd.DataFrame:
    """
    Convert user-supplied financial fields into the full feature vector.

    Parameters
    ----------
    raw : dict
        Required keys: monthly_income, monthly_expenses,
        existing_commitments, contribution_amount, bid_discount,
        remaining_months.

    Returns
    -------
    pd.DataFrame — one row, FEATURE_COLS columns.
    """
    income    = float(max(0, raw.get("monthly_income", 0)))
    expenses  = float(max(0, raw.get("monthly_expenses", 0)))
    commits   = float(max(0, raw.get("existing_commitments", 0)))
    contrib   = float(max(0, raw.get("contribution_amount", 0)))
    bid_disc  = float(max(0, raw.get("bid_discount", 0)))
    rem_mo    = int(max(0, raw.get("remaining_months", 1)))

    total_outgoing  = expenses + commits + contrib
    disposable      = income - total_outgoing
    dti             = (commits + contrib) / (income + 1e-6)
    exp_ratio       = expenses / (income + 1e-6)
    # Months of buffer: how many months of (expenses+contrib) the
    # current disposable income × 3 can cover.
    monthly_need    = expenses + contrib
    savings_buffer  = (disposable * 3) / (monthly_need + 1e-6)

    row = {
        "monthly_income":          income,
        "monthly_expenses":        expenses,
        "existing_commitments":    commits,
        "contribution_amount":     contrib,
        "bid_discount":            bid_disc,
        "remaining_months":        rem_mo,
        "disposable_income":       float(disposable),
        "debt_to_income_ratio":    float(np.clip(dti, 0, 5)),
        "expense_to_income_ratio": float(np.clip(exp_ratio, 0, 5)),
        "savings_buffer_months":   float(np.clip(savings_buffer, -12, 24)),
    }
    return pd.DataFrame([row], columns=FEATURE_COLS)


def preprocess_dataset(df: pd.DataFrame) -> pd.DataFrame:
    """
    Preprocess the full financial safety dataset.
    Computes derived columns and clips outliers.
    Returns cleaned DataFrame with FEATURE_COLS + 'label'.
    """
    df = df.copy()
    inc = df["monthly_income"].clip(lower=1)

    if "disposable_income" not in df.columns:
        df["disposable_income"] = (
            df["monthly_income"]
            - df["monthly_expenses"]
            - df["existing_commitments"]
            - df["contribution_amount"]
        )

    if "debt_to_income_ratio" not in df.columns:
        df["debt_to_income_ratio"] = (
            (df["existing_commitments"] + df["contribution_amount"]) / inc
        ).clip(0, 5)

    if "expense_to_income_ratio" not in df.columns:
        df["expense_to_income_ratio"] = (df["monthly_expenses"] / inc).clip(0, 5)

    if "savings_buffer_months" not in df.columns:
        monthly_need = df["monthly_expenses"] + df["contribution_amount"]
        df["savings_buffer_months"] = (
            df["disposable_income"] * 3 / (monthly_need + 1e-6)
        ).clip(-12, 24)

    return df


def label_to_text(label: int) -> str:
    return LABEL_MAP.get(int(label), "unknown")


def get_factor_explanation(feature_row: dict, importances: dict) -> list[dict]:
    """
    Returns a human-readable list of factors that most influenced the
    prediction, based on the model's feature importances.

    Parameters
    ----------
    feature_row  : dict — the computed feature vector values
    importances  : dict — {feature_name: importance_score} from trained model

    Returns
    -------
    List of dicts: [{feature, value, importance, interpretation}]
    sorted by importance descending.
    """
    INTERPRETATIONS = {
        "debt_to_income_ratio": lambda v: (
            "Very high debt load relative to income" if v > 0.5
            else "Moderate debt load" if v > 0.3
            else "Manageable debt load"
        ),
        "expense_to_income_ratio": lambda v: (
            "Expenses consume most of income" if v > 0.65
            else "High expense ratio" if v > 0.50
            else "Reasonable expense ratio"
        ),
        "disposable_income": lambda v: (
            "Negative disposable income — deficit situation" if v < 0
            else "Very low disposable income" if v < 2000
            else "Adequate disposable income"
        ),
        "savings_buffer_months": lambda v: (
            "No financial buffer" if v < 0.5
            else "Thin buffer — less than 1 month" if v < 1
            else "Reasonable savings buffer"
        ),
        "contribution_amount": lambda v: (
            f"Monthly contribution of ₹{v:,.0f}"
        ),
        "bid_discount": lambda v: (
            f"Proposed bid discount of ₹{v:,.0f}"
        ),
    }

    factors = []
    for feat, imp in sorted(importances.items(), key=lambda x: -x[1]):
        val = feature_row.get(feat, 0)
        interp_fn = INTERPRETATIONS.get(feat)
        interp = interp_fn(val) if interp_fn else f"Value: {val:.2f}"
        factors.append({
            "feature":        feat,
            "value":          round(float(val), 4),
            "importance":     round(float(imp), 4),
            "interpretation": interp,
        })
    return factors[:6]   # top 6 factors
