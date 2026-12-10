-- ============================================================
-- Migration: AI Module Tables
-- Digital Chit Fund Platform — AI Layer (Additive Only)
-- Date: 2026-08-18
-- ============================================================
-- These tables store AI analysis results.
-- No existing tables are altered. No existing data is affected.
-- All AI predictions are advisory — human review is required.
-- ============================================================

-- ── 1. AI KYC Results ─────────────────────────────────────────────────────
-- Stores per-document AI analysis output from the local ML backend.
CREATE TABLE IF NOT EXISTS ai_kyc_results (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  doc_type         TEXT NOT NULL,                        -- aadhaarFront | aadhaarBack | panCard | selfie | addressProof
  storage_key      TEXT,                                 -- reference to Supabase Storage path (no raw data stored here)

  -- Quality detection
  quality_label    TEXT,                                 -- clear | blurry | dark | cropped
  quality_conf     NUMERIC(5,4),                         -- 0.0 – 1.0
  quality_issue    TEXT,                                 -- human-readable issue message or null

  -- Duplicate detection
  is_duplicate     BOOLEAN DEFAULT false,
  duplicate_review BOOLEAN DEFAULT false,               -- needs human review (possible match)
  duplicate_score  NUMERIC(5,4),                         -- highest similarity score found
  duplicate_match_user_id UUID REFERENCES users(id) ON DELETE SET NULL,

  -- Tampering detection
  tampering_label  TEXT,                                 -- genuine | suspicious
  tampering_score  NUMERIC(5,4),                         -- anomaly score 0.0 – 1.0

  -- OCR consistency
  ocr_available    BOOLEAN DEFAULT false,
  ocr_consistent   BOOLEAN,                             -- null if OCR not available
  ocr_confidence   NUMERIC(5,4),
  ocr_mismatches   JSONB DEFAULT '[]',                   -- list of field names that did not match

  -- Overall AI verdict (computed from above)
  ai_overall       TEXT DEFAULT 'pending'
                   CHECK (ai_overall IN ('pending','pass','review','flag')),

  -- Workflow
  analysed_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  reviewed_by      UUID REFERENCES users(id) ON DELETE SET NULL,
  reviewed_at      TIMESTAMPTZ,
  review_note      TEXT
);

CREATE INDEX IF NOT EXISTS idx_ai_kyc_user    ON ai_kyc_results(user_id);
CREATE INDEX IF NOT EXISTS idx_ai_kyc_doc     ON ai_kyc_results(doc_type);
CREATE INDEX IF NOT EXISTS idx_ai_kyc_overall ON ai_kyc_results(ai_overall);
CREATE INDEX IF NOT EXISTS idx_ai_kyc_dup     ON ai_kyc_results(is_duplicate);


-- ── 2. AI Fraud Alerts ────────────────────────────────────────────────────
-- Stores per-bid/per-member fraud risk scores from the local ML backend.
-- Records are ADVISORY only. No automated action is taken on these.
CREATE TABLE IF NOT EXISTS ai_fraud_alerts (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  group_id            UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  bid_id              UUID REFERENCES bids(id) ON DELETE SET NULL,

  -- Model output
  fraud_label         TEXT NOT NULL
                      CHECK (fraud_label IN ('normal','suspicious','high_priority_review')),
  fraud_confidence    NUMERIC(5,4),
  anomaly_score       NUMERIC(5,4),
  probabilities       JSONB DEFAULT '{}',               -- per-class probability breakdown
  feature_values      JSONB DEFAULT '{}',               -- input features for transparency

  -- Workflow
  acknowledged        BOOLEAN DEFAULT false,
  acknowledged_by     UUID REFERENCES users(id) ON DELETE SET NULL,
  acknowledged_at     TIMESTAMPTZ,
  admin_note          TEXT,

  created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_ai_fraud_user    ON ai_fraud_alerts(user_id);
CREATE INDEX IF NOT EXISTS idx_ai_fraud_group   ON ai_fraud_alerts(group_id);
CREATE INDEX IF NOT EXISTS idx_ai_fraud_label   ON ai_fraud_alerts(fraud_label);
CREATE INDEX IF NOT EXISTS idx_ai_fraud_created ON ai_fraud_alerts(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_ai_fraud_ack     ON ai_fraud_alerts(acknowledged);


-- ── 3. AI Financial Flags ─────────────────────────────────────────────────
-- Stores per-member financial affordability assessments.
-- Input values are self-declared by the member.
CREATE TABLE IF NOT EXISTS ai_financial_flags (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id              UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  group_id             UUID REFERENCES groups(id) ON DELETE SET NULL,

  -- Model output
  safety_label         TEXT NOT NULL
                       CHECK (safety_label IN ('affordable','needs_financial_review','potential_financial_pressure')),
  safety_confidence    NUMERIC(5,4),
  probabilities        JSONB DEFAULT '{}',
  top_factors          JSONB DEFAULT '[]',              -- list of {feature, value, importance, interpretation}
  derived_values       JSONB DEFAULT '{}',              -- disposable_income, dti, etc.

  -- Self-declared inputs (stored for audit — no verification implied)
  monthly_income       NUMERIC(12,2),
  monthly_expenses     NUMERIC(12,2),
  existing_commitments NUMERIC(12,2),
  contribution_amount  NUMERIC(12,2),
  bid_discount         NUMERIC(12,2),
  remaining_months     INT,

  -- Workflow
  acknowledged         BOOLEAN DEFAULT false,
  acknowledged_by      UUID REFERENCES users(id) ON DELETE SET NULL,
  acknowledged_at      TIMESTAMPTZ,
  admin_note           TEXT,

  created_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_ai_fin_user    ON ai_financial_flags(user_id);
CREATE INDEX IF NOT EXISTS idx_ai_fin_group   ON ai_financial_flags(group_id);
CREATE INDEX IF NOT EXISTS idx_ai_fin_label   ON ai_financial_flags(safety_label);
CREATE INDEX IF NOT EXISTS idx_ai_fin_created ON ai_financial_flags(created_at DESC);
