"""
kyc_ocr_infer.py
=================
OCR-based KYC information consistency check.

Uses locally installed Tesseract (via pytesseract) to extract text from an
uploaded document image and compares it against the member's profile fields.

NO external service is called. All processing is local.

If Tesseract is not installed, the module returns a graceful degraded result
with an explanatory message rather than crashing.
"""
import sys
import re
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

import cv2
import numpy as np

# Optional Tesseract import — degrade gracefully if not installed
try:
    import pytesseract
    TESSERACT_AVAILABLE = True
    # Tesseract binary path on Windows — adjust if installed elsewhere
    pytesseract.pytesseract.tesseract_cmd = r"C:\Program Files\Tesseract-OCR\tesseract.exe"
except ImportError:
    TESSERACT_AVAILABLE = False

from preprocessing.kyc_image_preprocessor import _load_image


def _preprocess_for_ocr(bgr: np.ndarray) -> np.ndarray:
    """Enhance contrast and threshold for better OCR accuracy."""
    gray    = cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)
    # Increase contrast
    clahe   = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))
    eq      = clahe.apply(gray)
    # Adaptive threshold
    thresh  = cv2.adaptiveThreshold(
        eq, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C, cv2.THRESH_BINARY, 11, 2
    )
    return thresh


def _extract_text(image_input) -> str:
    """Extract text from image using Tesseract. Returns empty string on failure."""
    if not TESSERACT_AVAILABLE:
        return ""
    try:
        bgr       = _load_image(image_input)
        processed = _preprocess_for_ocr(bgr)
        config    = "--oem 3 --psm 6 -l eng"
        text      = pytesseract.image_to_string(processed, config=config)
        return text.upper()
    except Exception:
        return ""


def _levenshtein(s1: str, s2: str) -> int:
    """Edit distance between two strings."""
    if not s1 or not s2:
        return max(len(s1), len(s2))
    m, n = len(s1), len(s2)
    dp = list(range(n + 1))
    for i in range(1, m + 1):
        prev, dp[0] = dp[0], i
        for j in range(1, n + 1):
            temp   = dp[j]
            dp[j]  = prev if s1[i-1] == s2[j-1] else 1 + min(prev, dp[j], dp[j-1])
            prev   = temp
    return dp[n]


def _fuzzy_match(text_body: str, target: str, threshold: float = 0.75) -> dict:
    """
    Check whether `target` (profile field) appears in `text_body` (OCR text).
    Uses Levenshtein similarity on sliding windows for robust matching.
    """
    target  = target.upper().strip()
    if not target or len(target) < 3:
        return {"found": True, "score": 1.0, "note": "field too short to verify"}

    # Direct substring check first
    if target in text_body:
        return {"found": True, "score": 1.0, "note": "exact match"}

    # Sliding window Levenshtein
    best_score = 0.0
    tlen       = len(target)
    for start in range(0, max(1, len(text_body) - tlen + 1)):
        window    = text_body[start: start + tlen + 3]  # small padding
        dist      = _levenshtein(target, window[:tlen])
        score     = 1.0 - dist / max(tlen, 1)
        if score > best_score:
            best_score = score

    found = best_score >= threshold
    return {
        "found": found,
        "score": round(best_score, 4),
        "note":  "fuzzy match" if found else "not found in document text",
    }


def check_ocr_consistency(image_input, profile: dict) -> dict:
    """
    Extract text from document image and compare against member profile fields.

    Parameters
    ----------
    image_input : file path, bytes, or base64 string.
    profile     : dict with optional keys:
                    full_name, date_of_birth, aadhaar_number (last 4 digits),
                    pan_number, city, pincode.

    Returns
    -------
    dict:
        ocr_available      : bool
        raw_text_length    : int   — character count of extracted text
        field_checks       : dict  — per-field match result
        mismatches         : list  — fields that failed matching
        overall_consistent : bool  — True if no critical mismatches
        confidence         : float — proportion of verified fields that matched
        note               : str
    """
    if not TESSERACT_AVAILABLE:
        return {
            "ocr_available":      False,
            "raw_text_length":    0,
            "field_checks":       {},
            "mismatches":         [],
            "overall_consistent": None,
            "confidence":         None,
            "note": (
                "Tesseract OCR is not installed on this server. "
                "Install Tesseract and ensure it is in the system PATH to enable "
                "OCR consistency checking. Download: "
                "https://github.com/UB-Mannheim/tesseract/wiki"
            ),
        }

    text = _extract_text(image_input)

    FIELDS_TO_CHECK = {
        "full_name":       profile.get("full_name", ""),
        "city":            profile.get("city", ""),
        "pincode":         profile.get("pincode", ""),
    }
    # For Aadhaar, only check last 4 digits (privacy)
    aadh = str(profile.get("aadhaar_number", "")).strip()
    if len(aadh) >= 4:
        FIELDS_TO_CHECK["aadhaar_last4"] = aadh[-4:]

    pan = str(profile.get("pan_number", "")).strip()
    if len(pan) >= 4:
        FIELDS_TO_CHECK["pan_number"] = pan

    field_checks = {}
    mismatches   = []

    for field, value in FIELDS_TO_CHECK.items():
        if not value:
            continue
        result = _fuzzy_match(text, str(value))
        field_checks[field] = result
        if not result["found"]:
            mismatches.append(field)

    checked   = len(field_checks)
    matched   = sum(1 for v in field_checks.values() if v["found"])
    confidence = matched / checked if checked > 0 else None

    overall_consistent = len(mismatches) == 0 if checked > 0 else None

    note = (
        "All verifiable fields matched the document text."
        if overall_consistent
        else f"Fields not found in document text: {', '.join(mismatches)}. "
             "This may be due to OCR quality limitations or a data discrepancy. "
             "Requires administrator review."
    ) if checked > 0 else "No profile fields provided for comparison."

    # Do NOT return the raw OCR text — it may contain sensitive personal data
    return {
        "ocr_available":      True,
        "raw_text_length":    len(text),
        "field_checks":       field_checks,
        "mismatches":         mismatches,
        "overall_consistent": overall_consistent,
        "confidence":         round(confidence, 4) if confidence is not None else None,
        "note":               note,
    }
