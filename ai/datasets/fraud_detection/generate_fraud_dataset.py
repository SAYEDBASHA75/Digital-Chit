"""
generate_fraud_dataset.py
==========================
Generates a SYNTHETIC dataset for chit fund fraud / anomaly detection.

IMPORTANT: Entirely synthetic. Distributions are designed to reflect realistic
chit fund bidding and payment behaviour patterns. No real member data is used.

Labels:
  0 — normal
  1 — suspicious
  2 — high_priority_review

Features derived from bid and contribution records per member per group-month.

Output: datasets/fraud_detection/fraud_features.csv
"""

import numpy as np
import pandas as pd
from pathlib import Path

RNG = np.random.default_rng(42)
OUTPUT = Path(__file__).parent / "fraud_features.csv"

N_NORMAL   = 2000
N_SUSPICIOUS = 500
N_HIGH     = 200


def _clamp(arr, lo, hi):
    return np.clip(arr, lo, hi)


def gen_normal(n):
    monthly_contribution = RNG.choice([2000, 3000, 5000, 10000, 15000, 20000], n)
    group_avg_bid = monthly_contribution * RNG.uniform(0.85, 0.98, n)
    bid_amount    = group_avg_bid * RNG.uniform(0.90, 1.10, n)
    return pd.DataFrame({
        "monthly_contribution":    monthly_contribution,
        "bid_amount":              _clamp(bid_amount, 500, 50000),
        "bid_deviation_pct":       _clamp((bid_amount - group_avg_bid) / group_avg_bid * 100,
                                         -20, 20),
        "bids_this_month":         RNG.integers(1, 2, n),
        "total_bids_lifetime":     RNG.integers(1, 12, n),
        "months_since_last_win":   RNG.integers(5, 24, n),
        "contribution_gap_months": RNG.integers(0, 1, n),
        "late_payment_ratio":      _clamp(RNG.beta(1.5, 8, n), 0, 0.25),
        "avg_days_late":           _clamp(RNG.exponential(2, n), 0, 10),
        "bid_timing_hour":         RNG.integers(9, 18, n),
        "unique_bid_partners":     RNG.integers(0, 2, n),
        "same_hour_bids_in_group": RNG.integers(0, 1, n),
        "account_age_months":      RNG.integers(6, 48, n),
        "kyc_verified":            RNG.choice([1], n),  # all verified in normal
        "label": 0,
    })


def gen_suspicious(n):
    monthly_contribution = RNG.choice([2000, 5000, 10000], n)
    group_avg_bid = monthly_contribution * RNG.uniform(0.85, 0.98, n)
    # suspicious: unusually high or low bids, frequent bidding
    bid_amount = group_avg_bid * RNG.choice(
        [RNG.uniform(1.30, 1.90, n), RNG.uniform(0.30, 0.65, n)],
        axis=0, p=None
    )
    # simulate either too high or too low
    bid_amount = np.where(RNG.random(n) > 0.5,
                          group_avg_bid * RNG.uniform(1.30, 1.90, n),
                          group_avg_bid * RNG.uniform(0.30, 0.65, n))
    return pd.DataFrame({
        "monthly_contribution":    monthly_contribution,
        "bid_amount":              _clamp(bid_amount, 100, 60000),
        "bid_deviation_pct":       _clamp((bid_amount - group_avg_bid) / group_avg_bid * 100,
                                         -70, 100),
        "bids_this_month":         RNG.integers(2, 4, n),
        "total_bids_lifetime":     RNG.integers(8, 20, n),
        "months_since_last_win":   RNG.integers(1, 6, n),
        "contribution_gap_months": RNG.integers(1, 3, n),
        "late_payment_ratio":      _clamp(RNG.beta(4, 5, n), 0.20, 0.70),
        "avg_days_late":           _clamp(RNG.exponential(8, n), 3, 30),
        "bid_timing_hour":         RNG.integers(0, 24, n),
        "unique_bid_partners":     RNG.integers(2, 5, n),
        "same_hour_bids_in_group": RNG.integers(1, 4, n),
        "account_age_months":      RNG.integers(1, 10, n),
        "kyc_verified":            RNG.choice([0, 1], n, p=[0.3, 0.7]),
        "label": 1,
    })


def gen_high_priority(n):
    monthly_contribution = RNG.choice([5000, 10000, 20000], n)
    group_avg_bid = monthly_contribution * RNG.uniform(0.85, 0.98, n)
    # extreme deviation, coordinated timing
    bid_amount = group_avg_bid * RNG.uniform(1.60, 2.50, n)
    return pd.DataFrame({
        "monthly_contribution":    monthly_contribution,
        "bid_amount":              _clamp(bid_amount, 1000, 80000),
        "bid_deviation_pct":       _clamp((bid_amount - group_avg_bid) / group_avg_bid * 100,
                                         50, 200),
        "bids_this_month":         RNG.integers(4, 8, n),
        "total_bids_lifetime":     RNG.integers(15, 30, n),
        "months_since_last_win":   RNG.integers(0, 2, n),
        "contribution_gap_months": RNG.integers(3, 8, n),
        "late_payment_ratio":      _clamp(RNG.beta(6, 3, n), 0.50, 1.00),
        "avg_days_late":           _clamp(RNG.exponential(15, n), 10, 60),
        "bid_timing_hour":         RNG.integers(0, 5, n),   # odd hours
        "unique_bid_partners":     RNG.integers(5, 12, n),  # many coordination links
        "same_hour_bids_in_group": RNG.integers(4, 10, n),
        "account_age_months":      RNG.integers(0, 4, n),
        "kyc_verified":            RNG.choice([0, 1], n, p=[0.6, 0.4]),
        "label": 2,
    })


if __name__ == "__main__":
    df = pd.concat([
        gen_normal(N_NORMAL),
        gen_suspicious(N_SUSPICIOUS),
        gen_high_priority(N_HIGH),
    ], ignore_index=True).sample(frac=1, random_state=42).reset_index(drop=True)

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(OUTPUT, index=False)
    print(f"[Fraud Dataset] Saved {len(df)} rows → {OUTPUT}")
    print(df["label"].value_counts().rename({0:"normal",1:"suspicious",2:"high_priority"}))
