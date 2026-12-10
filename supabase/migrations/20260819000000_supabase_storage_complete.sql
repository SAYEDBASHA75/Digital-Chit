-- ============================================================
-- Migration: Supabase Storage & Operational Tables (Complete)
-- Digital Chit Fund Platform
-- Date: 2026-08-19
-- Idempotent — safe to run multiple times (all guards in place)
-- ============================================================

-- ══════════════════════════════════════════════════════════════
-- 1. ADD AI VECTOR COLUMNS TO user_documents
-- ══════════════════════════════════════════════════════════════
-- gallery_vector: HOG-projected feature vector for duplicate detection
-- phash:          Perceptual hash for fast image similarity lookup
DO $$ BEGIN
  ALTER TABLE user_documents ADD COLUMN IF NOT EXISTS gallery_vector JSONB;
  ALTER TABLE user_documents ADD COLUMN IF NOT EXISTS phash TEXT;
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Could not add columns to user_documents: %', SQLERRM;
END $$;

CREATE INDEX IF NOT EXISTS idx_user_documents_phash
  ON user_documents(phash)
  WHERE phash IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_user_documents_gallery_vector
  ON user_documents USING GIN (gallery_vector)
  WHERE gallery_vector IS NOT NULL;


-- ══════════════════════════════════════════════════════════════
-- 2. ADD gallery_storage_key COLUMN TO ai_kyc_results
-- ══════════════════════════════════════════════════════════════
-- References the Supabase Storage path where the gallery
-- (HOG-projected vector + phash) blob for this document is kept.
DO $$ BEGIN
  ALTER TABLE ai_kyc_results ADD COLUMN IF NOT EXISTS gallery_storage_key TEXT;
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Could not add gallery_storage_key to ai_kyc_results: %', SQLERRM;
END $$;

CREATE INDEX IF NOT EXISTS idx_ai_kyc_gallery_key
  ON ai_kyc_results(gallery_storage_key)
  WHERE gallery_storage_key IS NOT NULL;


-- ══════════════════════════════════════════════════════════════
-- 3. contribution_schedules TABLE
-- ══════════════════════════════════════════════════════════════
-- One row per (member × month) for a group, tracking payment
-- obligations across the full chit cycle.
CREATE TABLE IF NOT EXISTS contribution_schedules (
  id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id    UUID         NOT NULL REFERENCES groups(id)  ON DELETE CASCADE,
  user_id     UUID         NOT NULL REFERENCES users(id)   ON DELETE CASCADE,
  month       INT          NOT NULL CHECK (month >= 1),
  amount      NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  due_date    DATE         NOT NULL,
  status      TEXT         NOT NULL DEFAULT 'pending'
              CHECK (status IN ('pending', 'paid', 'overdue', 'waived')),
  paid_date   DATE,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
  UNIQUE (group_id, user_id, month)
);

CREATE INDEX IF NOT EXISTS idx_cs_group_id
  ON contribution_schedules(group_id);

CREATE INDEX IF NOT EXISTS idx_cs_user_id
  ON contribution_schedules(user_id);

CREATE INDEX IF NOT EXISTS idx_cs_status
  ON contribution_schedules(status);

CREATE INDEX IF NOT EXISTS idx_cs_due_date
  ON contribution_schedules(due_date);

CREATE INDEX IF NOT EXISTS idx_cs_group_month
  ON contribution_schedules(group_id, month);


-- ══════════════════════════════════════════════════════════════
-- 4. audit_log TABLE
-- ══════════════════════════════════════════════════════════════
-- Immutable record of every significant platform action.
-- user_id uses SET NULL so logs survive account deletion.
CREATE TABLE IF NOT EXISTS audit_log (
  id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID         REFERENCES users(id) ON DELETE SET NULL,
  action      TEXT         NOT NULL,
  table_name  TEXT,
  record_id   TEXT,
  old_data    JSONB,
  new_data    JSONB,
  ip_address  TEXT,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_audit_log_user_id
  ON audit_log(user_id);

CREATE INDEX IF NOT EXISTS idx_audit_log_action
  ON audit_log(action);

CREATE INDEX IF NOT EXISTS idx_audit_log_table_name
  ON audit_log(table_name);

CREATE INDEX IF NOT EXISTS idx_audit_log_record_id
  ON audit_log(record_id);

CREATE INDEX IF NOT EXISTS idx_audit_log_created_at
  ON audit_log(created_at DESC);


-- ══════════════════════════════════════════════════════════════
-- 5. FUNCTION: fn_auto_create_contribution_schedule()
-- ══════════════════════════════════════════════════════════════
-- Fires AFTER INSERT on group_members.
-- Reads the parent group's (duration, monthly_contribution, start_date)
-- and inserts one contribution_schedule row for every month that has
-- not yet had its due_date pass (i.e. all remaining months from
-- GREATEST(current_month, 1) through duration).
-- Uses ON CONFLICT DO NOTHING so it is safe to re-run if the trigger
-- fires more than once for the same member.
CREATE OR REPLACE FUNCTION fn_auto_create_contribution_schedule()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_duration             INT;
  v_monthly_contribution NUMERIC(12,2);
  v_start_date           DATE;
  v_current_month        INT;
  v_month_offset         INT;
  v_due_date             DATE;
BEGIN
  -- Fetch the group configuration
  SELECT
    duration,
    monthly_contribution,
    start_date,
    COALESCE(current_month, 1)
  INTO
    v_duration,
    v_monthly_contribution,
    v_start_date,
    v_current_month
  FROM groups
  WHERE id = NEW.group_id;

  -- Guard: skip if group not found or config is incomplete
  IF v_duration IS NULL OR v_monthly_contribution IS NULL OR v_start_date IS NULL THEN
    RAISE NOTICE 'fn_auto_create_contribution_schedule: group % config incomplete, skipping.', NEW.group_id;
    RETURN NEW;
  END IF;

  -- Insert one row per remaining month (from current_month to duration, inclusive)
  FOR v_month_offset IN v_current_month .. v_duration LOOP
    -- due_date = start_date + (month_offset - 1) full months
    v_due_date := (v_start_date + ((v_month_offset - 1) * INTERVAL '1 month'))::DATE;

    INSERT INTO contribution_schedules
      (group_id, user_id, month, amount, due_date, status)
    VALUES
      (NEW.group_id, NEW.user_id, v_month_offset, v_monthly_contribution, v_due_date, 'pending')
    ON CONFLICT (group_id, user_id, month)
    DO NOTHING;
  END LOOP;

  RETURN NEW;
END;
$$;


-- ══════════════════════════════════════════════════════════════
-- 6. TRIGGER: trg_contribution_schedule
-- ══════════════════════════════════════════════════════════════
-- Drop and recreate so the migration is idempotent.
DROP TRIGGER IF EXISTS trg_contribution_schedule ON group_members;

CREATE TRIGGER trg_contribution_schedule
  AFTER INSERT ON group_members
  FOR EACH ROW
  EXECUTE FUNCTION fn_auto_create_contribution_schedule();


-- ══════════════════════════════════════════════════════════════
-- 7. FUNCTION: fn_mark_overdue_contributions()
-- ══════════════════════════════════════════════════════════════
-- Call this daily (via pg_cron, Edge Function CRON, or manually)
-- to flip pending rows whose due_date has passed to 'overdue'.
-- Updates both contributions and contribution_schedules tables.
CREATE OR REPLACE FUNCTION fn_mark_overdue_contributions()
RETURNS JSONB
LANGUAGE plpgsql
AS $$
DECLARE
  v_contributions_updated  INT;
  v_schedules_updated      INT;
BEGIN
  -- Mark overdue contributions
  UPDATE contributions
  SET status = 'overdue'
  WHERE status = 'pending'
    AND due_date < CURRENT_DATE;

  GET DIAGNOSTICS v_contributions_updated = ROW_COUNT;

  -- Mark overdue contribution_schedules
  UPDATE contribution_schedules
  SET status = 'overdue'
  WHERE status = 'pending'
    AND due_date < CURRENT_DATE;

  GET DIAGNOSTICS v_schedules_updated = ROW_COUNT;

  RETURN jsonb_build_object(
    'contributions_marked_overdue',  v_contributions_updated,
    'schedules_marked_overdue',      v_schedules_updated,
    'run_at',                        now()
  );
END;
$$;


-- ══════════════════════════════════════════════════════════════
-- END OF MIGRATION
-- ══════════════════════════════════════════════════════════════
