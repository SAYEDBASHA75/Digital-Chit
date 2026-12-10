"""
fraud_feature_engineer.py
==========================
Builds per-member-per-group feature vectors from raw bid and contribution data
for the fraud detection model.

Input format (dict or DataFrame row):
  - monthly_contribution   : float  — group monthly contribution amount
  - bid_amount             : float  — the bid placed
  - group_avg_bid          : float  — mean bid for that group/month
  - bids_this_month        : int    — number of bids placed by member this month
  - total_bids_lifetime    : int    — all-time bids placed by member
  - months_since_last_win  : int    — how many months ago member last won (99 if never)
  - contribution_gap_months: int    — number of months member missed contributions
  - late_payment_ratio     : float  — proportion of payments made late [0,1]
  - avg_days_late          : float  — average days payment was late
  - bid_timing_hour        : int    — hour of day bid was submitted (0-23)
  - unique_bid_partners    : int    — unique members who bid within same 10-min window
  - same_hour_bids_in_group: int    — bids from other members within same hour
  - account_age_months     : int    — how old the member account is in months
  - kyc_verified           : int    — 1 if KYC approved, 0 otherwise

Returns a 1-row DataFrame ready for model.predict().
"""

import numpy as np
import pandas as pd

FEATURE_COLS = [
    "monthly_contribution",
    "bid_amount",
    "bid_deviation_pct",
    "bids_this_month",
    "total_bids_lifetime",
    "months_since_last_win",
    "contribution_gap_months",
    "late_payment_ratio",
    "avg_days_late",
    "bid_timing_hour",
    "unique_bid_partners",
    "same_hour_bids_in_group",
    "account_age_months",
    "kyc_verified",
]

LABEL_MAP = {0: "normal", 1: "suspicious", 2: "high_priority_review"}


def build_feature_vector(raw: dict) -> pd.DataFrame:
    """
    Convert raw bid/contribution fields into the feature vector expected by
    the trained fraud model.

    Parameters
    ----------
    raw : dict
        Must contain at minimum: monthly_contribution, bid_amount,
        group_avg_bid. All other fields default to safe values if absent.

    Returns
    -------
    pd.DataFrame with one row and FEATURE_COLS columns.
    """
    mc   = float(raw.get("monthly_contribution", 5000))
    ba   = float(raw.get("bid_amount", mc))
    gavg = float(raw.get("group_avg_bid", mc * 0.92))

    dev_pct = ((ba - gavg) / (gavg + 1e-6)) * 100

    row = {
        "monthly_contribution":    mc,
        "bid_amount":              ba,
        "bid_deviation_pct":       float(np.clip(dev_pct, -300, 300)),
        "bids_this_month":         int(raw.get("bids_this_month", 1)),
        "total_bids_lifetime":     int(raw.get("total_bids_lifetime", 1)),
        "months_since_last_win":   int(raw.get("months_since_last_win", 99)),
        "contribution_gap_months": int(raw.get("contribution_gap_months", 0)),
        "late_payment_ratio":      float(np.clip(raw.get("late_payment_ratio", 0.0), 0, 1)),
        "avg_days_late":           float(max(0, raw.get("avg_days_late", 0.0))),
        "bid_timing_hour":         int(np.clip(raw.get("bid_timing_hour", 12), 0, 23)),
        "unique_bid_partners":     int(max(0, raw.get("unique_bid_partners", 0))),
        "same_hour_bids_in_group": int(max(0, raw.get("same_hour_bids_in_group", 0))),
        "account_age_months":      int(max(0, raw.get("account_age_months", 12))),
        "kyc_verified":            int(bool(raw.get("kyc_verified", 1))),
    }
    return pd.DataFrame([row], columns=FEATURE_COLS)


def preprocess_dataset(df: pd.DataFrame) -> pd.DataFrame:
    """
    Preprocess a full fraud dataset DataFrame.
    Computes derived features, handles missing values and returns
    a cleaned DataFrame with FEATURE_COLS + 'label'.
    """
    df = df.copy()

    # Compute bid_deviation_pct if not already present
    if "bid_deviation_pct" not in df.columns:
        # Approximate group_avg_bid as 0.92 × monthly_contribution
        group_avg = df["monthly_contribution"] * 0.92
        df["bid_deviation_pct"] = (
            (df["bid_amount"] - group_avg) / (group_avg + 1e-6) * 100
        ).clip(-300, 300)

    # Fill any missing columns with defaults
    defaults = {
        "bids_this_month":         1,
        "total_bids_lifetime":     1,
        "months_since_last_win":   99,
        "contribution_gap_months": 0,
        "late_payment_ratio":      0.0,
        "avg_days_late":           0.0,
        "bid_timing_hour":         12,
        "unique_bid_partners":     0,
        "same_hour_bids_in_group": 0,
        "account_age_months":      12,
        "kyc_verified":            1,
    }
    for col, val in defaults.items():
        if col not in df.columns:
            df[col] = val

    df["late_payment_ratio"]  = df["late_payment_ratio"].clip(0, 1)
    df["kyc_verified"]        = df["kyc_verified"].fillna(1).astype(int)
    df["bid_timing_hour"]     = df["bid_timing_hour"].clip(0, 23)

    return df


def label_to_text(label: int) -> str:
    return LABEL_MAP.get(int(label), "unknown")
