"""
generate_kyc_quality_dataset.py
================================
Generates a SYNTHETIC dataset for KYC document image quality classification.

IMPORTANT: This dataset is entirely synthetic and is intended only for initial
model development. It simulates feature distributions observed in real document
image quality studies. No real personal documents are used anywhere.

Classes:
  0 — clear        (good quality, usable document)
  1 — blurry       (Laplacian variance below threshold)
  2 — dark         (low mean brightness)
  3 — cropped      (unusual aspect ratio / edge cut-off indicators)

Output: datasets/kyc_quality/kyc_quality_features.csv
"""

import numpy as np
import pandas as pd
from pathlib import Path

RNG = np.random.default_rng(42)
N_PER_CLASS = 800          # 800 samples per class → 3 200 total
OUTPUT = Path(__file__).parent / "kyc_quality_features.csv"


def _clamp(arr: np.ndarray, lo: float, hi: float) -> np.ndarray:
    return np.clip(arr, lo, hi)


def generate_clear(n: int) -> pd.DataFrame:
    """High Laplacian variance, good brightness, standard aspect ratio."""
    return pd.DataFrame({
        "laplacian_var":      _clamp(RNG.normal(350, 80,  n), 80,  900),
        "mean_brightness":    _clamp(RNG.normal(155, 25,  n), 80,  240),
        "brightness_std":     _clamp(RNG.normal(55,  12,  n), 20,  110),
        "edge_density":       _clamp(RNG.normal(0.18, 0.04, n), 0.05, 0.45),
        "aspect_ratio":       _clamp(RNG.normal(1.42, 0.08, n), 1.20, 1.70),
        "noise_level":        _clamp(RNG.normal(8,   3,   n), 2,   25),
        "contrast_ratio":     _clamp(RNG.normal(0.72, 0.08, n), 0.45, 0.95),
        "dark_pixel_ratio":   _clamp(RNG.normal(0.05, 0.02, n), 0.00, 0.20),
        "bright_pixel_ratio": _clamp(RNG.normal(0.04, 0.02, n), 0.00, 0.15),
        "border_crop_score":  _clamp(RNG.normal(0.08, 0.03, n), 0.00, 0.30),
        "label": 0,
    })


def generate_blurry(n: int) -> pd.DataFrame:
    """Very low Laplacian variance, reduced edge density."""
    return pd.DataFrame({
        "laplacian_var":      _clamp(RNG.normal(28,  15,  n), 2,   90),
        "mean_brightness":    _clamp(RNG.normal(148, 30,  n), 70,  230),
        "brightness_std":     _clamp(RNG.normal(35,  10,  n), 10,  80),
        "edge_density":       _clamp(RNG.normal(0.05, 0.02, n), 0.01, 0.15),
        "aspect_ratio":       _clamp(RNG.normal(1.41, 0.10, n), 1.10, 1.80),
        "noise_level":        _clamp(RNG.normal(6,   3,   n), 1,   20),
        "contrast_ratio":     _clamp(RNG.normal(0.42, 0.10, n), 0.15, 0.70),
        "dark_pixel_ratio":   _clamp(RNG.normal(0.08, 0.04, n), 0.00, 0.30),
        "bright_pixel_ratio": _clamp(RNG.normal(0.05, 0.03, n), 0.00, 0.20),
        "border_crop_score":  _clamp(RNG.normal(0.10, 0.04, n), 0.00, 0.35),
        "label": 1,
    })


def generate_dark(n: int) -> pd.DataFrame:
    """Low brightness, high dark-pixel ratio."""
    return pd.DataFrame({
        "laplacian_var":      _clamp(RNG.normal(180, 70,  n), 30,  500),
        "mean_brightness":    _clamp(RNG.normal(45,  18,  n), 10,  100),
        "brightness_std":     _clamp(RNG.normal(28,  10,  n), 8,   65),
        "edge_density":       _clamp(RNG.normal(0.09, 0.03, n), 0.02, 0.25),
        "aspect_ratio":       _clamp(RNG.normal(1.42, 0.09, n), 1.15, 1.75),
        "noise_level":        _clamp(RNG.normal(12,  5,   n), 3,   35),
        "contrast_ratio":     _clamp(RNG.normal(0.30, 0.08, n), 0.08, 0.60),
        "dark_pixel_ratio":   _clamp(RNG.normal(0.60, 0.12, n), 0.25, 0.92),
        "bright_pixel_ratio": _clamp(RNG.normal(0.01, 0.01, n), 0.00, 0.06),
        "border_crop_score":  _clamp(RNG.normal(0.09, 0.03, n), 0.00, 0.28),
        "label": 2,
    })


def generate_cropped(n: int) -> pd.DataFrame:
    """High border-crop score, unusual aspect ratios."""
    return pd.DataFrame({
        "laplacian_var":      _clamp(RNG.normal(310, 90,  n), 60,  700),
        "mean_brightness":    _clamp(RNG.normal(150, 28,  n), 75,  235),
        "brightness_std":     _clamp(RNG.normal(52,  13,  n), 18,  105),
        "edge_density":       _clamp(RNG.normal(0.22, 0.06, n), 0.08, 0.50),
        "aspect_ratio":       _clamp(RNG.normal(0.85, 0.25, n), 0.40, 2.50),
        "noise_level":        _clamp(RNG.normal(9,   4,   n), 2,   30),
        "contrast_ratio":     _clamp(RNG.normal(0.65, 0.10, n), 0.35, 0.90),
        "dark_pixel_ratio":   _clamp(RNG.normal(0.06, 0.03, n), 0.00, 0.22),
        "bright_pixel_ratio": _clamp(RNG.normal(0.05, 0.03, n), 0.00, 0.20),
        "border_crop_score":  _clamp(RNG.normal(0.68, 0.14, n), 0.30, 0.98),
        "label": 3,
    })


if __name__ == "__main__":
    frames = [
        generate_clear(N_PER_CLASS),
        generate_blurry(N_PER_CLASS),
        generate_dark(N_PER_CLASS),
        generate_cropped(N_PER_CLASS),
    ]
    df = pd.concat(frames, ignore_index=True).sample(frac=1, random_state=42).reset_index(drop=True)
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    df.to_csv(OUTPUT, index=False)
    print(f"[KYC Quality Dataset] Saved {len(df)} rows → {OUTPUT}")
    print(df["label"].value_counts().rename({0:"clear",1:"blurry",2:"dark",3:"cropped"}))
