"""
main.py — Digital Chit Fund AI Backend
========================================
FastAPI server exposing all three AI modules as local HTTP endpoints.

All models load from ../models/*.joblib at startup.
No external AI API calls. No internet access required for inference.

Run:
    cd ai/
    uvicorn api.main:app --host 127.0.0.1 --port 8000 --reload

Endpoints:
    GET  /api/health
    POST /api/kyc/quality
    POST /api/kyc/duplicate-check
    POST /api/kyc/tampering
    POST /api/kyc/ocr-consistency
    POST /api/fraud/analyse
    POST /api/financial/assess
"""

import sys
import base64
import logging
from pathlib import Path
from typing import Optional

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))

from fastapi import FastAPI, HTTPException, UploadFile, File, Form, Body
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("ai_backend")

app = FastAPI(
    title="Digital Chit Fund — Local AI Backend",
    description=(
        "Locally-hosted ML inference API. No external AI services used. "
        "All predictions come from models trained locally using scikit-learn."
    ),
    version="1.0.0",
)

# Allow requests from the Vite dev server and the production build
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5173", "http://localhost:4173",
                   "http://localhost:3000", "http://127.0.0.1:5173"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Lazy-load inference modules ───────────────────────────────────────────────
# Loaded on first request to avoid import-time errors if a model file is missing.
_quality_infer    = None
_tampering_infer  = None
_duplicate_infer  = None
_ocr_infer        = None
_fraud_infer      = None
_financial_infer  = None

def _get_quality():
    global _quality_infer
    if _quality_infer is None:
        from inference.kyc_quality_infer import predict_quality
        _quality_infer = predict_quality
    return _quality_infer

def _get_tampering():
    global _tampering_infer
    if _tampering_infer is None:
        from inference.kyc_tampering_infer import predict_tampering
        _tampering_infer = predict_tampering
    return _tampering_infer

def _get_duplicate():
    global _duplicate_infer
    if _duplicate_infer is None:
        from inference.kyc_duplicate_infer import check_duplicate, build_gallery_vector
        _duplicate_infer = (check_duplicate, build_gallery_vector)
    return _duplicate_infer

def _get_ocr():
    global _ocr_infer
    if _ocr_infer is None:
        from inference.kyc_ocr_infer import check_ocr_consistency
        _ocr_infer = check_ocr_consistency
    return _ocr_infer

def _get_fraud():
    global _fraud_infer
    if _fraud_infer is None:
        from inference.fraud_infer import predict_fraud
        _fraud_infer = predict_fraud
    return _fraud_infer

def _get_financial():
    global _financial_infer
    if _financial_infer is None:
        from inference.financial_safety_infer import predict_financial_safety
        _financial_infer = predict_financial_safety
    return _financial_infer


# ── Pydantic Models ───────────────────────────────────────────────────────────

class FraudInput(BaseModel):
    monthly_contribution:    float = Field(..., ge=0)
    bid_amount:              float = Field(..., ge=0)
    group_avg_bid:           float = Field(..., ge=0)
    bids_this_month:         int   = Field(1, ge=0)
    total_bids_lifetime:     int   = Field(1, ge=0)
    months_since_last_win:   int   = Field(99, ge=0)
    contribution_gap_months: int   = Field(0, ge=0)
    late_payment_ratio:      float = Field(0.0, ge=0.0, le=1.0)
    avg_days_late:           float = Field(0.0, ge=0.0)
    bid_timing_hour:         int   = Field(12, ge=0, le=23)
    unique_bid_partners:     int   = Field(0, ge=0)
    same_hour_bids_in_group: int   = Field(0, ge=0)
    account_age_months:      int   = Field(12, ge=0)
    kyc_verified:            int   = Field(1, ge=0, le=1)


class FinancialInput(BaseModel):
    monthly_income:        float = Field(..., ge=0)
    monthly_expenses:      float = Field(..., ge=0)
    existing_commitments:  float = Field(0.0, ge=0)
    contribution_amount:   float = Field(..., ge=0)
    bid_discount:          float = Field(0.0, ge=0)
    remaining_months:      int   = Field(1, ge=1)


class DuplicateCheckInput(BaseModel):
    image_base64: str                        # base64-encoded incoming document
    gallery: list[dict] = Field(default=[])  # list of stored gallery entries


class OcrConsistencyInput(BaseModel):
    image_base64: str
    profile: dict = Field(default={})


# ── Endpoints ─────────────────────────────────────────────────────────────────

@app.get("/api/health")
def health():
    """Check which models are loaded and available."""
    models_dir = ROOT / "models"
    model_files = {
        "kyc_quality":        (models_dir / "kyc_quality_model.joblib").exists(),
        "kyc_duplicate_pca":  (models_dir / "kyc_duplicate_pca.joblib").exists(),
        "kyc_tampering":      (models_dir / "kyc_tampering_model.joblib").exists(),
        "fraud_rf":           (models_dir / "fraud_rf_model.joblib").exists(),
        "fraud_iforest":      (models_dir / "fraud_iforest_model.joblib").exists(),
        "financial_safety":   (models_dir / "financial_safety_model.joblib").exists(),
    }
    all_ok = all(model_files.values())
    return {
        "status":        "ok" if all_ok else "partial",
        "models_loaded": model_files,
        "note":          "All models run locally. No external AI API calls.",
    }


@app.post("/api/kyc/quality")
async def kyc_quality(file: UploadFile = File(...)):
    """
    Assess document image quality.
    Returns: label (clear/blurry/dark/cropped), confidence, issue message.
    """
    try:
        image_bytes = await file.read()
        result      = _get_quality()(image_bytes)
        logger.info(f"[KYC Quality] label={result['label']} conf={result['confidence']}")
        return result
    except Exception as e:
        logger.error(f"[KYC Quality] Error: {e}")
        raise HTTPException(status_code=500, detail=f"Quality analysis failed: {str(e)}")


@app.post("/api/kyc/quality-b64")
async def kyc_quality_b64(body: dict = Body(...)):
    """Quality check via JSON body with base64 image (alternative to multipart)."""
    try:
        b64   = body.get("image_base64", "")
        if b64.startswith("data:"):
            _, b64 = b64.split(",", 1)
        image_bytes = base64.b64decode(b64)
        result      = _get_quality()(image_bytes)
        return result
    except Exception as e:
        logger.error(f"[KYC Quality B64] Error: {e}")
        raise HTTPException(status_code=500, detail=f"Quality analysis failed: {str(e)}")


@app.post("/api/kyc/tampering")
async def kyc_tampering(file: UploadFile = File(...)):
    """
    Assess whether a KYC document shows signs of tampering using ELA.
    Returns anomaly score and genuine/suspicious label.
    """
    try:
        image_bytes = await file.read()
        result      = _get_tampering()(image_bytes)
        logger.info(f"[KYC Tampering] label={result['label']} score={result['anomaly_score']}")
        return result
    except Exception as e:
        logger.error(f"[KYC Tampering] Error: {e}")
        raise HTTPException(status_code=500, detail=f"Tampering analysis failed: {str(e)}")


@app.post("/api/kyc/tampering-b64")
async def kyc_tampering_b64(body: dict = Body(...)):
    """Tampering check via JSON body with base64 image."""
    try:
        b64 = body.get("image_base64", "")
        if b64.startswith("data:"):
            _, b64 = b64.split(",", 1)
        image_bytes = base64.b64decode(b64)
        result      = _get_tampering()(image_bytes)
        return result
    except Exception as e:
        logger.error(f"[KYC Tampering B64] Error: {e}")
        raise HTTPException(status_code=500, detail=f"Tampering analysis failed: {str(e)}")


@app.post("/api/kyc/duplicate-check")
async def kyc_duplicate_check(body: DuplicateCheckInput):
    """
    Check if an incoming document is visually similar to existing stored docs.
    Returns similarity scores and duplicate/review flags.
    """
    try:
        b64 = body.image_base64
        if b64.startswith("data:"):
            _, b64 = b64.split(",", 1)
        image_bytes = base64.b64decode(b64)
        check_fn, _ = _get_duplicate()
        result      = check_fn(image_bytes, body.gallery)
        logger.info(f"[KYC Duplicate] is_duplicate={result['is_duplicate']}")
        return result
    except Exception as e:
        logger.error(f"[KYC Duplicate] Error: {e}")
        raise HTTPException(status_code=500, detail=f"Duplicate check failed: {str(e)}")


@app.post("/api/kyc/build-gallery-vector")
async def build_gallery_vector(body: dict = Body(...)):
    """
    Compute and return the gallery vector for a document to store in DB.
    Call this after a KYC document is accepted.
    """
    try:
        b64 = body.get("image_base64", "")
        if b64.startswith("data:"):
            _, b64 = b64.split(",", 1)
        image_bytes = base64.b64decode(b64)
        _, build_fn = _get_duplicate()
        result      = build_fn(image_bytes)
        return result
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Gallery vector failed: {str(e)}")


@app.post("/api/kyc/ocr-consistency")
async def kyc_ocr_consistency(body: OcrConsistencyInput):
    """
    Extract text from document using local OCR and compare against profile fields.
    No data is sent to any external service.
    """
    try:
        b64 = body.image_base64
        if b64.startswith("data:"):
            _, b64 = b64.split(",", 1)
        image_bytes = base64.b64decode(b64)
        result      = _get_ocr()(image_bytes, body.profile)
        return result
    except Exception as e:
        logger.error(f"[KYC OCR] Error: {e}")
        raise HTTPException(status_code=500, detail=f"OCR analysis failed: {str(e)}")


@app.post("/api/fraud/analyse")
async def fraud_analyse(body: FraudInput):
    """
    Analyse bid and contribution data for suspicious patterns.
    Returns label (normal/suspicious/high_priority_review), anomaly score, and feature values.
    Predictions are advisory only — no member should be automatically penalised.
    """
    try:
        result = _get_fraud()(body.model_dump())
        logger.info(f"[Fraud] label={result['label']} anomaly={result['anomaly_score']}")
        return result
    except Exception as e:
        logger.error(f"[Fraud] Error: {e}")
        raise HTTPException(status_code=500, detail=f"Fraud analysis failed: {str(e)}")


@app.post("/api/financial/assess")
async def financial_assess(body: FinancialInput):
    """
    Assess whether a member's proposed contribution and bid are financially affordable.
    Returns label (affordable/needs_review/pressure), contributing factors, and disclaimers.
    Not certified financial advice.
    """
    try:
        result = _get_financial()(body.model_dump())
        logger.info(f"[Financial] label={result['label']} conf={result['confidence']}")
        return result
    except Exception as e:
        logger.error(f"[Financial] Error: {e}")
        raise HTTPException(status_code=500, detail=f"Financial assessment failed: {str(e)}")
