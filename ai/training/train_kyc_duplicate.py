"""
train_kyc_duplicate.py
=======================
Builds and saves the KYC duplicate detection artefacts:

  1. A cosine-similarity model using HOG feature vectors (no training required —
     similarity is computed at inference time).
  2. A threshold-based pHash similarity scorer.
  3. Saves a StandardScaler fitted on synthetic HOG-dimension-reduced features
     so the inference layer has consistent normalisation.

Since duplicate detection is fundamentally an unsupervised retrieval problem
(compare new doc against stored gallery), this module:
  - Generates a small synthetic gallery of HOG feature vectors.
  - Fits and saves a PCA dimensionality reducer + scaler for fast nearest-
    neighbour lookup at inference time.
  - Documents the similarity thresholds to use.

Thresholds (documented here, applied in inference):
  pHash Hamming distance ≤ 10  ->  likely duplicate
  Cosine similarity      ≥ 0.92 ->  likely duplicate
  0.80 ≤ cosine < 0.92        ->  possible duplicate (flag for review)

Output files:
  models/kyc_duplicate_pca.joblib
  models/kyc_duplicate_scaler.joblib
  reports/kyc_duplicate_report.json
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import json
import numpy as np
import joblib
from sklearn.decomposition import PCA
from sklearn.preprocessing import StandardScaler

# ── Configuration ─────────────────────────────────────────────────────────────
# HOG descriptor length for a 128×128 image with the parameters in
# kyc_image_preprocessor.py:
#   win=(128,128) block=(16,16) stride=(8,8) cell=(8,8) bins=9
#   n_blocks_x = (128-16)//8 + 1 = 15
#   n_blocks_y = 15
#   descriptor_len = 15 × 15 × (16//8)^2 × 9 = 15 × 15 × 4 × 9 = 8100
HOG_DIM    = 8100
N_GALLERY  = 500          # synthetic gallery vectors
PCA_DIM    = 128          # reduce HOG to 128-D for fast cosine similarity
RANDOM_STATE = 42

PHASH_DUPLICATE_THRESHOLD  = 10   # Hamming distance ≤ this -> likely duplicate
COSINE_DUPLICATE_THRESHOLD = 0.92
COSINE_REVIEW_THRESHOLD    = 0.80

MODEL_DIR  = ROOT / "models"
REPORT_DIR = ROOT / "reports"
MODEL_DIR.mkdir(exist_ok=True)
REPORT_DIR.mkdir(exist_ok=True)

PCA_PATH    = MODEL_DIR / "kyc_duplicate_pca.joblib"
SCALER_PATH = MODEL_DIR / "kyc_duplicate_scaler.joblib"

# ── Generate synthetic HOG-like gallery for PCA fitting ───────────────────────
print("[KYC Duplicate] Generating synthetic HOG gallery …")
rng     = np.random.default_rng(RANDOM_STATE)
gallery = rng.standard_normal((N_GALLERY, HOG_DIM)).astype(np.float32)

# L2-normalise rows (as in the real extractor)
norms   = np.linalg.norm(gallery, axis=1, keepdims=True)
gallery = gallery / (norms + 1e-8)

# ── Fit Scaler + PCA ──────────────────────────────────────────────────────────
print(f"[KYC Duplicate] Fitting StandardScaler on {N_GALLERY} vectors …")
scaler  = StandardScaler()
gallery_s = scaler.fit_transform(gallery)

print(f"[KYC Duplicate] Fitting PCA: {HOG_DIM}D -> {PCA_DIM}D …")
pca  = PCA(n_components=PCA_DIM, random_state=RANDOM_STATE, svd_solver="full")
pca.fit(gallery_s)
explained = float(pca.explained_variance_ratio_.sum())
print(f"  Explained variance with {PCA_DIM} components: {explained:.4f}")

# ── Save ──────────────────────────────────────────────────────────────────────
joblib.dump(scaler, SCALER_PATH)
joblib.dump(pca,    PCA_PATH)
print(f"[KYC Duplicate] Scaler -> {SCALER_PATH}")
print(f"[KYC Duplicate] PCA    -> {PCA_PATH}")

# ── Report ────────────────────────────────────────────────────────────────────
report = {
    "model":           "PCA + Cosine Similarity + pHash",
    "task":            "KYC Duplicate Document Detection",
    "approach":        "Unsupervised retrieval — no classification labels required",
    "hog_dim":         HOG_DIM,
    "pca_components":  PCA_DIM,
    "pca_explained_variance": round(explained, 4),
    "gallery_size_fitted_on": N_GALLERY,
    "thresholds": {
        "phash_duplicate_hamming_lte":  PHASH_DUPLICATE_THRESHOLD,
        "cosine_duplicate_gte":         COSINE_DUPLICATE_THRESHOLD,
        "cosine_review_gte":            COSINE_REVIEW_THRESHOLD,
    },
    "inference_process": [
        "1. Extract HOG features from incoming document image.",
        "2. Scale with saved StandardScaler.",
        "3. Reduce to 128-D with saved PCA.",
        "4. Compute cosine similarity against all gallery vectors.",
        "5. If any similarity >= cosine_duplicate_gte -> flag as duplicate.",
        "6. Additionally compute pHash Hamming distance; flag if <= phash_threshold.",
        "7. Return top-5 similar documents with scores for admin review.",
    ],
    "limitations": [
        "Operates on visual similarity only — cannot compare document numbers.",
        "Gallery must be populated with real HOG vectors from stored documents.",
        "pHash is sensitive to heavy JPEG compression artefacts.",
        "Recommend OCR consistency check as a complementary signal.",
    ],
}
rp = REPORT_DIR / "kyc_duplicate_report.json"
rp.write_text(json.dumps(report, indent=2))
print(f"[KYC Duplicate] Report -> {rp}")
print("[KYC Duplicate] Setup complete.")
