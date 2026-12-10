# AI Backend Setup — Digital Chit Fund Platform

## Overview

This directory contains the full locally-trained ML system.
No external AI APIs are used. All inference runs from locally saved `.joblib` model files.

---

## Requirements

### Python
Python 3.10+ required. Install dependencies:

```bash
cd ai/
pip install -r requirements.txt
```

### Tesseract OCR (optional — for OCR consistency module)

The KYC OCR consistency check requires Tesseract installed locally.
Download the Windows installer from:
  https://github.com/UB-Mannheim/tesseract/wiki

Install to `C:\Program Files\Tesseract-OCR\` (default).

If Tesseract is not installed, the OCR endpoint still works but returns
`ocr_available: false` with a helpful message. All other AI features remain fully functional.

---

## Generating Datasets (first time only)

Datasets are SYNTHETIC. To regenerate:

```bash
cd ai/datasets/kyc_quality      && python generate_kyc_quality_dataset.py
cd ai/datasets/fraud_detection  && python generate_fraud_dataset.py
cd ai/datasets/financial_safety && python generate_financial_dataset.py
```

---

## Training Models (first time or re-training)

```bash
cd ai/
python training/train_kyc_quality.py
python training/train_kyc_duplicate.py
python training/train_kyc_tampering.py
python training/train_fraud_detection.py
python training/train_financial_safety.py
```

Trained models are saved to `ai/models/`.
Evaluation reports and plots are saved to `ai/reports/`.

---

## Starting the AI Backend Server

```bash
cd ai/
python -m uvicorn api.main:app --host 127.0.0.1 --port 8000
```

Or double-click `start_ai_server.bat`.

The server runs on **http://127.0.0.1:8000** (localhost only — not exposed externally).

### API Docs
Browse to http://127.0.0.1:8000/docs for the auto-generated Swagger UI.

---

## Endpoints

| Method | Path | Description |
|--------|------|-------------|
| GET | /api/health | Model load status |
| POST | /api/kyc/quality | Document quality (multipart file) |
| POST | /api/kyc/quality-b64 | Document quality (base64 JSON) |
| POST | /api/kyc/tampering | Tampering detection (multipart) |
| POST | /api/kyc/tampering-b64 | Tampering detection (base64 JSON) |
| POST | /api/kyc/duplicate-check | Duplicate detection (base64 + gallery) |
| POST | /api/kyc/build-gallery-vector | Build gallery entry for a new doc |
| POST | /api/kyc/ocr-consistency | OCR text vs profile field comparison |
| POST | /api/fraud/analyse | Bid/contribution fraud risk assessment |
| POST | /api/financial/assess | Member financial affordability assessment |

---

## Security Notes

- The server binds to `127.0.0.1` (localhost only). It is not exposed to the internet.
- Raw OCR text is never returned in responses to avoid leaking document content.
- Only the last 4 digits of Aadhaar are used in OCR comparison.
- No personal data is logged in model inference logs.
- Document images are processed in memory and not stored by the AI backend.

---

## Directory Structure

```
ai/
├── requirements.txt
├── SETUP.md
├── start_ai_server.bat
├── verify_imports.py
├── test_endpoints.py
├── datasets/
│   ├── kyc_quality/
│   ├── fraud_detection/
│   └── financial_safety/
├── preprocessing/
│   ├── kyc_image_preprocessor.py
│   ├── fraud_feature_engineer.py
│   └── financial_feature_engineer.py
├── training/
│   ├── train_kyc_quality.py
│   ├── train_kyc_duplicate.py
│   ├── train_kyc_tampering.py
│   ├── train_fraud_detection.py
│   └── train_financial_safety.py
├── models/                     <- saved .joblib model files
├── evaluation/
│   ├── evaluate_kyc_quality.py
│   ├── evaluate_fraud_detection.py
│   └── evaluate_financial_safety.py
├── inference/
│   ├── kyc_quality_infer.py
│   ├── kyc_tampering_infer.py
│   ├── kyc_duplicate_infer.py
│   ├── kyc_ocr_infer.py
│   ├── fraud_infer.py
│   └── financial_safety_infer.py
├── reports/                    <- confusion matrices, feature importance plots, JSON reports
└── api/
    └── main.py                 <- FastAPI server
```

---

## Important Limitations

All models are trained on SYNTHETIC datasets for initial development.

| Model | Limitation |
|-------|------------|
| KYC Quality | Real scanned documents may differ from synthetic feature distributions |
| KYC Tampering | ELA is affected by JPEG compression — not a forensic tool |
| KYC Duplicate | Visual similarity only — cannot compare document serial numbers |
| Fraud Detection | Synthetic patterns — retrain on real transaction history |
| Financial Safety | Self-declared income/expenses — no verification |

**None of these models produce legally binding outcomes.**
Human administrator review is required for all flagged cases.
