"""
generate_financial_dataset.py
==============================
Generates a SYNTHETIC dataset for the Financial Safety Guardian model.

IMPORTANT: Entirely synthetic. Distributions reflect realistic personal finance
profiles in the Indian middle-income demographic. No real member data is used.

Labels:
  0 — affordable               (member can safely meet contribution + bid)
  1 — needs_financial_review   (borderline — recommend counselling)
  2 — potential_financial_pressure (likely cannot sustain commitment)

Output: datasets/financial_safety/financial_features.csv
"""

import numpy as np
import pandas as pd
from pathlib import Path

RNG = np.random.default_rng(42)
OUTPUT = Path(__file__).parent / "financial_features.csv"

N_AFFORDABLE = 1500
N_REVIEW     = 800
N_PRESSURE   = 700


def _clamp(arr, lo, hi):
    return np.clip(arr, lo, hi)


def gen_affordable(n):
    income    = RNG.choice([25000, 35000, 50000, 75000, 100000, 150000], n)
    expenses  = income * RNG.uniform(0.30, 0.55, n)
    commits   = income * RNG.uniform(0.05, 0.15, n)
    contrib   = RNG.choice([2000, 3000, 5000, 7000, 10000], n)
    # Keep contrib well within disposable
    contrib   = np.minimum(contrib, (income - expenses - commits) * 0.40)
    bid_disc  = contrib * RNG.uniform(0.03, 0.12, n)
    rem_months = RNG.integers(3, 24, n)
    disposable = income - expenses - commits - contrib

    return pd.DataFrame({
        "monthly_income":           _clamp(income,    8000, 500000),
        "monthly_expenses":         _clamp(expenses,  3000, 300000),
        "existing_commitments":     _clamp(commits,   0,    100000),
        "contribution_amount":      _clamp(contrib,   500,  50000),
        "bid_discount":             _clamp(bid_disc,  0,    20000),
        "remaining_months":         rem_months,
        "disposable_income":        _clamp(disposable, 0,   200000),
        "debt_to_income_ratio":     _clamp((commits + contrib) / income, 0, 1),
        "expense_to_income_ratio":  _clamp(expenses / income, 0, 1),
        "savings_buffer_months":    _clamp(disposable * 3 / (expenses + contrib + 1), 0, 24),
        "label": 0,
    })


def gen_review(n):
    income    = RNG.choice([18000, 25000, 35000, 50000], n)
    expenses  = income * RNG.uniform(0.55, 0.72, n)
    commits   = income * RNG.uniform(0.10, 0.22, n)
    contrib   = RNG.choice([3000, 5000, 7000, 10000], n)
    contrib   = np.minimum(contrib, income * 0.30)
    bid_disc  = contrib * RNG.uniform(0.10, 0.25, n)
    rem_months = RNG.integers(2, 15, n)
    disposable = income - expenses - commits - contrib

    return pd.DataFrame({
        "monthly_income":           _clamp(income,    8000, 500000),
        "monthly_expenses":         _clamp(expenses,  3000, 300000),
        "existing_commitments":     _clamp(commits,   0,    100000),
        "contribution_amount":      _clamp(contrib,   500,  50000),
        "bid_discount":             _clamp(bid_disc,  0,    20000),
        "remaining_months":         rem_months,
        "disposable_income":        _clamp(disposable, -5000, 200000),
        "debt_to_income_ratio":     _clamp((commits + contrib) / income, 0, 1),
        "expense_to_income_ratio":  _clamp(expenses / income, 0, 1),
        "savings_buffer_months":    _clamp(disposable * 3 / (expenses + contrib + 1), 0, 12),
        "label": 1,
    })


def gen_pressure(n):
    income    = RNG.choice([12000, 15000, 20000, 25000], n)
    expenses  = income * RNG.uniform(0.70, 0.95, n)
    commits   = income * RNG.uniform(0.18, 0.35, n)
    contrib   = RNG.choice([5000, 7000, 10000, 15000], n)
    bid_disc  = contrib * RNG.uniform(0.20, 0.45, n)
    rem_months = RNG.integers(6, 24, n)
    disposable = income - expenses - commits - contrib  # often negative

    return pd.DataFrame({
        "monthly_income":           _clamp(income,    8000, 500000),
        "monthly_expenses":         _clamp(expenses,  3000, 300000),
        "existing_commitments":     _clamp(commits,   0,    100000),
        "contribution_amount":      _clamp(contrib,   500,  50000),
        "bid_discount":             _clamp(bid_disc,  0,    20000),
        "remaining_months":         rem_months,
        "disposable_income":        _clamp(disposable, -30000, 200000),
        "debt_to_income_ratio":     _clamp((commits + contrib) / income, 0, 2),
        "expense_to_income_ratio":  _clamp(expenses / income, 0, 1),
        "savings_buffer_months":    _clamp(disposable * 3 / (expenses + contrib + 1), -6, 6),
        "label": 2,
    })


if __name__ == "__main__":
    df = pd.concat([
        gen_affordable(N_AFFORDABLE),
        gen_review(N_REVIEW),
        gen_pressure(N_PRESSURE),
    ], ignore_index=True).sample(frac=1, random_state=42).reset_index(drop=True)

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(OUTPUT, index=False)
    print(f"[Financial Dataset] Saved {len(df)} rows → {OUTPUT}")
    print(df["label"].value_counts().rename({0:"affordable",1:"needs_review",2:"pressure"}))
