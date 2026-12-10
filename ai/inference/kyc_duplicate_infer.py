"""
kyc_duplicate_infer.py
=======================
Inference wrapper for KYC duplicate document detection.

Approach:
  1. Compute pHash of incoming document.
  2. Extract HOG features, project through PCA, and compute cosine similarity
     against a provided gallery of previously stored document vectors.
  3. Return similarity scores, duplicate flags, and top matches.

The gallery is populated from stored KYC documents at application runtime.
Gallery vectors should be pre-computed and cached (not recomputed on every call).
"""
import sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import numpy as np
import joblib
from preprocessing.kyc_image_preprocessor import (
    extract_hog_features, compute_phash, phash_similarity, hamming_distance
)

_SCALER = joblib.load(ROOT / "models" / "kyc_duplicate_scaler.joblib")
_PCA    = joblib.load(ROOT / "models" / "kyc_duplicate_pca.joblib")

PHASH_DUPLICATE_THRESHOLD  = 10    # Hamming distance <= this -> likely duplicate
COSINE_DUPLICATE_THRESHOLD = 0.92
COSINE_REVIEW_THRESHOLD    = 0.80


def _project(hog_vec: np.ndarray) -> np.ndarray:
    """Scale + PCA-reduce a single HOG vector."""
    scaled = _SCALER.transform(hog_vec.reshape(1, -1))
    return _PCA.transform(scaled)[0]


def _cosine_sim(a: np.ndarray, b: np.ndarray) -> float:
    denom = (np.linalg.norm(a) * np.linalg.norm(b))
    if denom < 1e-8:
        return 0.0
    return float(np.dot(a, b) / denom)


def build_gallery_vector(image_input) -> dict:
    """
    Compute the gallery entry for a document.
    Call this when a new KYC document is accepted and store the result.

    Returns:
        {
          "hog_projected": list[float],  -- 128-D PCA vector, store in DB
          "phash":         str,           -- pHash hex string, store in DB
        }
    """
    hog  = extract_hog_features(image_input)
    proj = _project(hog)
    phsh = compute_phash(image_input)
    return {
        "hog_projected": proj.tolist(),
        "phash":         phsh,
    }


def check_duplicate(image_input, gallery: list[dict]) -> dict:
    """
    Compare an incoming document against the existing gallery.

    Parameters
    ----------
    image_input : file path, bytes, or base64 string — the incoming document.
    gallery     : list of dicts, each with:
                    "user_id"       : str
                    "doc_type"      : str
                    "hog_projected" : list[float]  (128-D)
                    "phash"         : str

    Returns
    -------
    dict:
        is_duplicate   : bool   — True if any match exceeds duplicate threshold
        needs_review   : bool   — True if any match is in the review range
        top_matches    : list   — up to 5 closest matches with scores
        phash_incoming : str    — pHash of incoming image
        model          : str
    """
    hog_in  = extract_hog_features(image_input)
    proj_in = _project(hog_in)
    phsh_in = compute_phash(image_input)

    matches = []
    for entry in gallery:
        try:
            proj_stored = np.array(entry["hog_projected"], dtype=np.float32)
            phsh_stored = entry.get("phash", "")
            cos_sim     = _cosine_sim(proj_in, proj_stored)
            ph_sim      = phash_similarity(phsh_in, phsh_stored) if phsh_stored else 0.0
            ph_dist     = hamming_distance(phsh_in, phsh_stored) if phsh_stored else 999
            combined    = 0.6 * cos_sim + 0.4 * ph_sim
            matches.append({
                "user_id":          entry.get("user_id", "unknown"),
                "doc_type":         entry.get("doc_type", "unknown"),
                "cosine_similarity": round(cos_sim, 4),
                "phash_similarity":  round(ph_sim, 4),
                "phash_hamming":     ph_dist,
                "combined_score":    round(combined, 4),
                "is_duplicate":      ph_dist <= PHASH_DUPLICATE_THRESHOLD
                                     or cos_sim >= COSINE_DUPLICATE_THRESHOLD,
            })
        except Exception:
            continue

    matches.sort(key=lambda x: x["combined_score"], reverse=True)
    top_matches  = matches[:5]
    is_duplicate = any(m["is_duplicate"] for m in top_matches)
    needs_review = any(
        COSINE_REVIEW_THRESHOLD <= m["cosine_similarity"] < COSINE_DUPLICATE_THRESHOLD
        for m in top_matches
    )

    return {
        "is_duplicate":   is_duplicate,
        "needs_review":   needs_review and not is_duplicate,
        "top_matches":    top_matches,
        "phash_incoming": phsh_in,
        "model":          "PCA + Cosine Similarity + pHash (locally trained, synthetic gallery)",
        "note":           (
            "Duplicate flags require human administrator review. "
            "Visual similarity does not confirm document identity fraud."
        ),
    }
