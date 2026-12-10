-- ============================================================
-- Migration: Complete Database Schema for Digital Chit Fund App
-- All tables for every user interaction and data entry
-- Date: 2026-08-17
-- ============================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";


-- ══════════════════════════════════════════════════════════════
-- ADD MISSING COLUMNS to existing tables (safe — IF NOT EXISTS)
-- ══════════════════════════════════════════════════════════════

-- users: add missing columns
DO $$ BEGIN
  ALTER TABLE users ADD COLUMN IF NOT EXISTS email TEXT UNIQUE;
  ALTER TABLE users ADD COLUMN IF NOT EXISTS phone TEXT UNIQUE;
  ALTER TABLE users ADD COLUMN IF NOT EXISTS name TEXT;
  ALTER TABLE users ADD COLUMN IF NOT EXISTS role TEXT DEFAULT 'member';
  ALTER TABLE users ADD COLUMN IF NOT EXISTS avatar_url TEXT;
  ALTER TABLE users ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT true;
  ALTER TABLE users ADD COLUMN IF NOT EXISTS two_fa_enabled BOOLEAN NOT NULL DEFAULT false;
  ALTER TABLE users ADD COLUMN IF NOT EXISTS two_fa_enabled_at TIMESTAMPTZ;
  ALTER TABLE users ADD COLUMN IF NOT EXISTS last_login_at TIMESTAMPTZ;
  ALTER TABLE users ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT now();
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- login_events: add missing columns
DO $$ BEGIN
  ALTER TABLE login_events ADD COLUMN IF NOT EXISTS user_id UUID;
  ALTER TABLE login_events ADD COLUMN IF NOT EXISTS identifier TEXT DEFAULT '';
  ALTER TABLE login_events ADD COLUMN IF NOT EXISTS login_type TEXT DEFAULT 'email';
  ALTER TABLE login_events ADD COLUMN IF NOT EXISTS success BOOLEAN DEFAULT false;
  ALTER TABLE login_events ADD COLUMN IF NOT EXISTS reason TEXT;
  ALTER TABLE login_events ADD COLUMN IF NOT EXISTS ip_address TEXT;
  ALTER TABLE login_events ADD COLUMN IF NOT EXISTS user_agent TEXT;
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- groups: add missing columns
DO $$ BEGIN
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS name TEXT;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS total_members INT DEFAULT 2;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS monthly_contribution NUMERIC(12,2) DEFAULT 0;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS duration INT DEFAULT 1;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS total_amount NUMERIC(14,2) DEFAULT 0;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS start_date DATE DEFAULT CURRENT_DATE;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS next_bid_date DATE;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS organizer_upi_id TEXT;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS organizer_name TEXT;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS current_month INT DEFAULT 1;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'active';
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS invite_code TEXT;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS created_by UUID;
  ALTER TABLE groups ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT now();
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- group_members: add missing columns
DO $$ BEGIN
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS group_id UUID;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS user_id UUID;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS name TEXT;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS email TEXT;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS phone TEXT;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS role TEXT DEFAULT 'member';
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS contributions_paid INT DEFAULT 0;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS has_won_bid BOOLEAN DEFAULT false;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS won_month INT;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS joined_date TIMESTAMPTZ DEFAULT now();
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS added_by UUID;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS left_at TIMESTAMPTZ;
  ALTER TABLE group_members ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT now();
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- bids: add missing columns
DO $$ BEGIN
  ALTER TABLE bids ADD COLUMN IF NOT EXISTS group_id UUID;
  ALTER TABLE bids ADD COLUMN IF NOT EXISTS user_id UUID;
  ALTER TABLE bids ADD COLUMN IF NOT EXISTS bid_amount NUMERIC(12,2) DEFAULT 0;
  ALTER TABLE bids ADD COLUMN IF NOT EXISTS month INT DEFAULT 1;
  ALTER TABLE bids ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'pending';
  ALTER TABLE bids ADD COLUMN IF NOT EXISTS winner_name TEXT;
  ALTER TABLE bids ADD COLUMN IF NOT EXISTS bid_date TIMESTAMPTZ DEFAULT now();
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- payments: add missing columns
DO $$ BEGIN
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS short_ref TEXT;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS user_id UUID;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS group_id UUID;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS group_name TEXT;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS amount NUMERIC(12,2) DEFAULT 0;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS recipient_upi_id TEXT;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS recipient_name TEXT;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS month INT;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS note TEXT;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'pending';
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS utr_number TEXT;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS app_used TEXT;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS initiated_at TIMESTAMPTZ DEFAULT now();
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS expires_at TIMESTAMPTZ;
  ALTER TABLE payments ADD COLUMN IF NOT EXISTS confirmed_at TIMESTAMPTZ;
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- transactions: add missing columns
DO $$ BEGIN
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS user_id UUID;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS payment_id UUID;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS short_ref TEXT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS group_id UUID;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS group_name TEXT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS amount NUMERIC(12,2) DEFAULT 0;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS recipient_upi_id TEXT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS recipient_name TEXT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS app_used TEXT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS utr_number TEXT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS razorpay_payment_id TEXT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS razorpay_order_id TEXT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'pending';
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS type TEXT DEFAULT 'contribution';
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS month INT;
  ALTER TABLE transactions ADD COLUMN IF NOT EXISTS note TEXT;
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- alerts: add missing columns
DO $$ BEGIN
  ALTER TABLE alerts ADD COLUMN IF NOT EXISTS group_id UUID;
  ALTER TABLE alerts ADD COLUMN IF NOT EXISTS user_id UUID;
  ALTER TABLE alerts ADD COLUMN IF NOT EXISTS message TEXT;
  ALTER TABLE alerts ADD COLUMN IF NOT EXISTS alert_type TEXT DEFAULT 'info';
  ALTER TABLE alerts ADD COLUMN IF NOT EXISTS is_read BOOLEAN DEFAULT false;
  ALTER TABLE alerts ADD COLUMN IF NOT EXISTS sent_by_name TEXT;
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- kyc_records: add missing columns
DO $$ BEGIN
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS user_id UUID;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS user_name TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS user_email TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS user_role TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS full_name TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS date_of_birth DATE;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS gender TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS father_name TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS address_line1 TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS address_line2 TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS city TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS state TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS pincode TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS aadhaar_number TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS pan_number TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS bank_account_no TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS bank_ifsc TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS bank_name TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS documents JSONB DEFAULT '{}';
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS personal_details JSONB DEFAULT '{}';
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS status TEXT DEFAULT 'draft';
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS review_note TEXT;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS submitted_at TIMESTAMPTZ;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMPTZ;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS reviewed_by UUID;
  ALTER TABLE kyc_records ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ DEFAULT now();
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- user_documents: add missing columns
DO $$ BEGIN
  ALTER TABLE user_documents ADD COLUMN IF NOT EXISTS user_id UUID;
  ALTER TABLE user_documents ADD COLUMN IF NOT EXISTS doc_type TEXT;
  ALTER TABLE user_documents ADD COLUMN IF NOT EXISTS storage_key TEXT;
  ALTER TABLE user_documents ADD COLUMN IF NOT EXISTS file_type TEXT;
  ALTER TABLE user_documents ADD COLUMN IF NOT EXISTS file_size INT;
  ALTER TABLE user_documents ADD COLUMN IF NOT EXISTS uploaded_at TIMESTAMPTZ DEFAULT now();
EXCEPTION WHEN OTHERS THEN NULL;
END $$;

-- ══════════════════════════════════════════════════════════════
-- 1. USERS — Core user profile & credentials
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS users (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email           TEXT NOT NULL UNIQUE,
  phone           TEXT NOT NULL UNIQUE,
  name            TEXT NOT NULL,
  role            TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('admin', 'member')),
  avatar_url      TEXT,
  is_active       BOOLEAN NOT NULL DEFAULT true,
  two_fa_enabled  BOOLEAN NOT NULL DEFAULT false,
  two_fa_enabled_at TIMESTAMPTZ,
  last_login_at   TIMESTAMPTZ,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_phone ON users(phone);
CREATE INDEX IF NOT EXISTS idx_users_role  ON users(role);


-- ══════════════════════════════════════════════════════════════
-- 2. LOGIN_EVENTS — Every sign-in attempt (success & failure)
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS login_events (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID REFERENCES users(id) ON DELETE SET NULL,
  identifier  TEXT NOT NULL,               -- email or phone used
  login_type  TEXT NOT NULL DEFAULT 'email' CHECK (login_type IN ('email', 'phone')),
  success     BOOLEAN NOT NULL DEFAULT false,
  reason      TEXT,                         -- failure reason if !success
  ip_address  TEXT,
  user_agent  TEXT,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_login_events_user    ON login_events(user_id);
CREATE INDEX IF NOT EXISTS idx_login_events_created ON login_events(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_login_events_success ON login_events(success);


-- ══════════════════════════════════════════════════════════════
-- 3. OTP_CODES — 2FA setup, password reset codes
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS otp_codes (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  code        TEXT NOT NULL,
  purpose     TEXT NOT NULL CHECK (purpose IN ('2fa', 'password_reset')),
  expires_at  TIMESTAMPTZ NOT NULL,
  used        BOOLEAN NOT NULL DEFAULT false,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_otp_codes_user    ON otp_codes(user_id);
CREATE INDEX IF NOT EXISTS idx_otp_codes_purpose ON otp_codes(purpose);
CREATE INDEX IF NOT EXISTS idx_otp_codes_expires ON otp_codes(expires_at);


-- ══════════════════════════════════════════════════════════════
-- 4. GROUPS — Chit fund groups created by admins
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS groups (
  id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name                  TEXT NOT NULL,
  total_members         INT NOT NULL CHECK (total_members >= 2),
  monthly_contribution  NUMERIC(12,2) NOT NULL CHECK (monthly_contribution > 0),
  duration              INT NOT NULL CHECK (duration >= 1),       -- months
  total_amount          NUMERIC(14,2) NOT NULL,                    -- total_members × monthly_contribution
  start_date            DATE NOT NULL DEFAULT CURRENT_DATE,
  next_bid_date         DATE,
  organizer_upi_id      TEXT,
  organizer_name        TEXT,
  current_month         INT NOT NULL DEFAULT 1,
  status                TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'completed', 'cancelled', 'paused')),
  invite_code           TEXT UNIQUE,                               -- short code for joining
  created_by            UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_groups_status     ON groups(status);
CREATE INDEX IF NOT EXISTS idx_groups_created_by ON groups(created_by);
CREATE INDEX IF NOT EXISTS idx_groups_invite     ON groups(invite_code);


-- ══════════════════════════════════════════════════════════════
-- 5. GROUP_MEMBERS — Users enrolled in a chit group
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS group_members (
  id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id            UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name                TEXT,
  email               TEXT,
  phone               TEXT,
  role                TEXT NOT NULL DEFAULT 'member' CHECK (role IN ('admin', 'member')),
  contributions_paid  INT NOT NULL DEFAULT 0,
  has_won_bid         BOOLEAN NOT NULL DEFAULT false,
  won_month           INT,
  joined_date         TIMESTAMPTZ NOT NULL DEFAULT now(),
  added_by            UUID REFERENCES users(id),
  left_at             TIMESTAMPTZ,
  created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (group_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_group_members_group ON group_members(group_id);
CREATE INDEX IF NOT EXISTS idx_group_members_user  ON group_members(user_id);
CREATE INDEX IF NOT EXISTS idx_group_members_role  ON group_members(role);


-- ══════════════════════════════════════════════════════════════
-- 6. JOIN_REQUESTS — Pending requests to join a group
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS join_requests (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id      UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  group_name    TEXT,
  user_name     TEXT,
  user_email    TEXT,
  user_phone    TEXT,
  status        TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'rejected')),
  requested_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
  reviewed_by   UUID REFERENCES users(id),
  UNIQUE (group_id, user_id)
);

CREATE INDEX IF NOT EXISTS idx_join_requests_group  ON join_requests(group_id);
CREATE INDEX IF NOT EXISTS idx_join_requests_user   ON join_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_join_requests_status ON join_requests(status);


-- ══════════════════════════════════════════════════════════════
-- 7. BIDS — Auction bids placed by members each month
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS bids (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id    UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  bid_amount  NUMERIC(12,2) NOT NULL CHECK (bid_amount > 0),
  month       INT NOT NULL,
  status      TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'won', 'lost')),
  winner_name TEXT,
  bid_date    TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_bids_group  ON bids(group_id);
CREATE INDEX IF NOT EXISTS idx_bids_user   ON bids(user_id);
CREATE INDEX IF NOT EXISTS idx_bids_month  ON bids(group_id, month);
CREATE INDEX IF NOT EXISTS idx_bids_status ON bids(status);


-- ══════════════════════════════════════════════════════════════
-- 8. WINNER_ANNOUNCEMENTS — Monthly auction winners
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS winner_announcements (
  id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id              UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  group_name            TEXT,
  month                 INT NOT NULL,
  winner_user_id        UUID REFERENCES users(id),
  winner_name           TEXT,
  bid_amount            NUMERIC(12,2),
  dividend              NUMERIC(12,2),
  total_pool            NUMERIC(12,2),
  amount_sent           NUMERIC(12,2),
  sent_to               TEXT,                              -- UPI / account number of winner
  payment_note          TEXT,
  rebate_pool           NUMERIC(12,2),
  rebate_per_member     NUMERIC(12,2),
  announced_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
  announced_by          UUID REFERENCES users(id),
  payment_recorded_at   TIMESTAMPTZ,
  payment_recorded_by   UUID REFERENCES users(id),
  UNIQUE (group_id, month)
);

CREATE INDEX IF NOT EXISTS idx_winner_ann_group ON winner_announcements(group_id);
CREATE INDEX IF NOT EXISTS idx_winner_ann_month ON winner_announcements(group_id, month);


-- ══════════════════════════════════════════════════════════════
-- 9. CONTRIBUTIONS — Monthly member payments recorded
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS contributions (
  id              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id        UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  member_name     TEXT,
  amount          NUMERIC(12,2) NOT NULL,
  month           INT NOT NULL,
  due_date        DATE,
  paid_date       DATE,
  status          TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'paid', 'overdue', 'verified', 'waived')),
  payment_method  TEXT,                                     -- gpay | phonepe | paytm | razorpay | upi_qr | cash
  utr_number      TEXT,
  transaction_id  UUID,
  razorpay_payment_id TEXT,
  note            TEXT,
  verified_by     UUID REFERENCES users(id),
  verified_at     TIMESTAMPTZ,
  created_at      TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_contributions_group    ON contributions(group_id);
CREATE INDEX IF NOT EXISTS idx_contributions_user     ON contributions(user_id);
CREATE INDEX IF NOT EXISTS idx_contributions_month    ON contributions(group_id, month);
CREATE INDEX IF NOT EXISTS idx_contributions_status   ON contributions(status);


-- ══════════════════════════════════════════════════════════════
-- 10. PAYMENTS — Payment lifecycle (pending → success/failed/expired)
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS payments (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  short_ref        TEXT UNIQUE,                             -- CHF + 8 hex chars
  user_id          UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  group_id         UUID REFERENCES groups(id) ON DELETE SET NULL,
  group_name       TEXT,
  amount           NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  recipient_upi_id TEXT,
  recipient_name   TEXT,
  month            INT,
  note             TEXT,
  status           TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'success', 'failed', 'expired')),
  utr_number       TEXT,
  app_used         TEXT,                                    -- gpay | phonepe | paytm | razorpay | upi_qr
  initiated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at       TIMESTAMPTZ,
  confirmed_at     TIMESTAMPTZ,
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_payments_user      ON payments(user_id);
CREATE INDEX IF NOT EXISTS idx_payments_group     ON payments(group_id);
CREATE INDEX IF NOT EXISTS idx_payments_status    ON payments(status);
CREATE INDEX IF NOT EXISTS idx_payments_short_ref ON payments(short_ref);


-- ══════════════════════════════════════════════════════════════
-- 11. TRANSACTIONS — Completed financial records (audit trail)
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS transactions (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id              UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  payment_id           UUID REFERENCES payments(id) ON DELETE SET NULL,
  short_ref            TEXT,
  group_id             UUID REFERENCES groups(id) ON DELETE SET NULL,
  group_name           TEXT,
  amount               NUMERIC(12,2) NOT NULL,
  recipient_upi_id     TEXT,
  recipient_name       TEXT,
  app_used             TEXT,
  utr_number           TEXT,
  razorpay_payment_id  TEXT,
  razorpay_order_id    TEXT,
  status               TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'success', 'failed', 'verified')),
  type                 TEXT DEFAULT 'contribution',          -- contribution | winner_payout | refund
  month                INT,
  note                 TEXT,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_transactions_user    ON transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_transactions_group   ON transactions(group_id);
CREATE INDEX IF NOT EXISTS idx_transactions_status  ON transactions(status);
CREATE INDEX IF NOT EXISTS idx_transactions_created ON transactions(created_at DESC);
CREATE UNIQUE INDEX IF NOT EXISTS idx_transactions_utr ON transactions(utr_number) WHERE utr_number IS NOT NULL;


-- ══════════════════════════════════════════════════════════════
-- 12. UTR_SUBMISSIONS — Members submitting UTR proof of payment
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS utr_submissions (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id      UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  member_name   TEXT,
  member_email  TEXT,
  utr_number    TEXT NOT NULL,
  month         INT NOT NULL,
  amount        NUMERIC(12,2),
  status        TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'verified', 'rejected')),
  previous_utr  TEXT,
  note          TEXT,
  submitted_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  verified_at   TIMESTAMPTZ,
  verified_by   UUID REFERENCES users(id),
  UNIQUE (group_id, user_id, month)
);

CREATE INDEX IF NOT EXISTS idx_utr_submissions_group  ON utr_submissions(group_id);
CREATE INDEX IF NOT EXISTS idx_utr_submissions_user   ON utr_submissions(user_id);
CREATE INDEX IF NOT EXISTS idx_utr_submissions_status ON utr_submissions(status);
CREATE INDEX IF NOT EXISTS idx_utr_submissions_month  ON utr_submissions(group_id, month);


-- ══════════════════════════════════════════════════════════════
-- 13. ALERTS — Broadcast messages within a group
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS alerts (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id     UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  user_id      UUID REFERENCES users(id) ON DELETE SET NULL,
  message      TEXT NOT NULL,
  alert_type   TEXT NOT NULL DEFAULT 'info' CHECK (alert_type IN ('info', 'warning', 'payment', 'urgent', 'success')),
  is_read      BOOLEAN NOT NULL DEFAULT false,
  sent_by_name TEXT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_alerts_group   ON alerts(group_id);
CREATE INDEX IF NOT EXISTS idx_alerts_user    ON alerts(user_id);
CREATE INDEX IF NOT EXISTS idx_alerts_created ON alerts(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_alerts_type    ON alerts(alert_type);


-- ══════════════════════════════════════════════════════════════
-- 14. DELETE_REQUESTS — Group deletion with multi-member approval
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS delete_requests (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id       UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  requested_by   UUID NOT NULL REFERENCES users(id),
  approvals      JSONB NOT NULL DEFAULT '[]',
  total_members  INT NOT NULL DEFAULT 1,
  status         TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'cancelled')),
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (group_id)
);

CREATE INDEX IF NOT EXISTS idx_delete_requests_group  ON delete_requests(group_id);
CREATE INDEX IF NOT EXISTS idx_delete_requests_status ON delete_requests(status);


-- ══════════════════════════════════════════════════════════════
-- 15. KYC_RECORDS — Know Your Customer verification data
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS kyc_records (
  id               UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id          UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE UNIQUE,
  user_name        TEXT,
  user_email       TEXT,
  user_role        TEXT,
  -- Personal details
  full_name        TEXT,
  date_of_birth    DATE,
  gender           TEXT CHECK (gender IN ('male', 'female', 'other')),
  father_name      TEXT,
  address_line1    TEXT,
  address_line2    TEXT,
  city             TEXT,
  state            TEXT,
  pincode          TEXT,
  aadhaar_number   TEXT,
  pan_number       TEXT,
  bank_account_no  TEXT,
  bank_ifsc        TEXT,
  bank_name        TEXT,
  -- Document storage (base64 or storage key references)
  documents        JSONB DEFAULT '{}',
  personal_details JSONB DEFAULT '{}',
  -- Workflow
  status           TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'submitted', 'approved', 'rejected')),
  review_note      TEXT,
  submitted_at     TIMESTAMPTZ,
  reviewed_at      TIMESTAMPTZ,
  reviewed_by      UUID REFERENCES users(id),
  created_at       TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_kyc_records_user   ON kyc_records(user_id);
CREATE INDEX IF NOT EXISTS idx_kyc_records_status ON kyc_records(status);


-- ══════════════════════════════════════════════════════════════
-- 16. USER_DOCUMENTS — Profile photos, Aadhaar cards, etc.
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS user_documents (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  doc_type     TEXT NOT NULL CHECK (doc_type IN ('profilePhoto', 'aadhaarCard', 'panCard', 'bankStatement', 'other')),
  storage_key  TEXT NOT NULL,                              -- path in Supabase Storage
  file_type    TEXT,                                       -- MIME type
  file_size    INT,                                        -- bytes
  uploaded_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (user_id, doc_type)
);

CREATE INDEX IF NOT EXISTS idx_user_documents_user ON user_documents(user_id);
CREATE INDEX IF NOT EXISTS idx_user_documents_type ON user_documents(doc_type);


-- ══════════════════════════════════════════════════════════════
-- 17. CHAT_MESSAGES — AI ChitBot conversation history
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS chat_messages (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role        TEXT NOT NULL CHECK (role IN ('user', 'assistant')),
  content     TEXT NOT NULL,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_chat_messages_user    ON chat_messages(user_id);
CREATE INDEX IF NOT EXISTS idx_chat_messages_created ON chat_messages(created_at DESC);


-- ══════════════════════════════════════════════════════════════
-- 18. ACTIVITY_LOG — Comprehensive audit trail of user actions
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS activity_log (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      UUID REFERENCES users(id) ON DELETE SET NULL,
  event_type   TEXT NOT NULL,
  -- Event types include:
  --   signup | login | logout | page_view |
  --   group_create | group_join | group_leave |
  --   member_add | member_remove | member_role_change |
  --   bid_place | bid_resolve |
  --   payment_initiate | payment_confirm | payment_expire |
  --   utr_submit | utr_verify | utr_reject |
  --   kyc_save | kyc_submit | kyc_approve | kyc_reject |
  --   alert_send | winner_announce | winner_payment |
  --   chat_message | password_change | password_reset |
  --   2fa_setup | 2fa_verify |
  --   document_upload | document_delete |
  --   month_complete | group_delete_request
  entity_type  TEXT,                                       -- group | payment | bid | user | kyc | document | chat
  entity_id    TEXT,
  details      JSONB,
  ip_address   TEXT,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_activity_log_user       ON activity_log(user_id);
CREATE INDEX IF NOT EXISTS idx_activity_log_event_type ON activity_log(event_type);
CREATE INDEX IF NOT EXISTS idx_activity_log_entity     ON activity_log(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_activity_log_created    ON activity_log(created_at DESC);


-- ══════════════════════════════════════════════════════════════
-- 19. GROUP_SETTINGS_LOG — Admin config change audit trail
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS group_settings_log (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id     UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  changed_by   UUID REFERENCES users(id),
  field_name   TEXT NOT NULL,
  old_value    TEXT,
  new_value    TEXT,
  changed_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_group_settings_log_group ON group_settings_log(group_id);


-- ══════════════════════════════════════════════════════════════
-- 20. MONTH_COMPLETIONS — Tracks when admin marks a month done
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS month_completions (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id      UUID NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
  month         INT NOT NULL,
  completed_by  UUID NOT NULL REFERENCES users(id),
  completed_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (group_id, month)
);

CREATE INDEX IF NOT EXISTS idx_month_completions_group ON month_completions(group_id);


-- ══════════════════════════════════════════════════════════════
-- 21. NOTIFICATIONS — Per-user notification inbox
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS notifications (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title         TEXT NOT NULL,
  message       TEXT NOT NULL,
  type          TEXT NOT NULL DEFAULT 'info' CHECK (type IN ('info', 'payment', 'bid', 'winner', 'join', 'kyc', 'alert', 'system')),
  reference_id  TEXT,                                       -- ID of related entity
  reference_type TEXT,                                      -- group | payment | bid | kyc
  is_read       BOOLEAN NOT NULL DEFAULT false,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_notifications_user    ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_read    ON notifications(user_id, is_read);
CREATE INDEX IF NOT EXISTS idx_notifications_created ON notifications(created_at DESC);


-- ══════════════════════════════════════════════════════════════
-- 22. RAZORPAY_ORDERS — Razorpay payment gateway orders
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS razorpay_orders (
  id                   UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id              UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  razorpay_order_id    TEXT NOT NULL UNIQUE,
  razorpay_payment_id  TEXT,
  razorpay_signature   TEXT,
  short_ref            TEXT,
  group_id             UUID REFERENCES groups(id) ON DELETE SET NULL,
  group_name           TEXT,
  amount               NUMERIC(12,2) NOT NULL,
  currency             TEXT NOT NULL DEFAULT 'INR',
  month                INT,
  member_name          TEXT,
  note                 TEXT,
  status               TEXT NOT NULL DEFAULT 'created' CHECK (status IN ('created', 'paid', 'failed', 'refunded')),
  verified             BOOLEAN NOT NULL DEFAULT false,
  created_at           TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at           TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_razorpay_orders_user  ON razorpay_orders(user_id);
CREATE INDEX IF NOT EXISTS idx_razorpay_orders_order ON razorpay_orders(razorpay_order_id);
CREATE INDEX IF NOT EXISTS idx_razorpay_orders_group ON razorpay_orders(group_id);


-- ══════════════════════════════════════════════════════════════
-- 23. UTR_REGISTRY — Global UTR de-duplication registry
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS utr_registry (
  utr_number  TEXT PRIMARY KEY,
  payment_id  UUID REFERENCES payments(id) ON DELETE SET NULL,
  user_id     UUID REFERENCES users(id) ON DELETE SET NULL,
  registered_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_utr_registry_user ON utr_registry(user_id);


-- ══════════════════════════════════════════════════════════════
-- 24. USER_SESSIONS — Active session tracking
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS user_sessions (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash   TEXT NOT NULL,
  ip_address   TEXT,
  user_agent   TEXT,
  device_type  TEXT,                                        -- mobile | desktop | tablet
  is_active    BOOLEAN NOT NULL DEFAULT true,
  expires_at   TIMESTAMPTZ NOT NULL,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_seen_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_user_sessions_user   ON user_sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_user_sessions_active ON user_sessions(is_active);


-- ══════════════════════════════════════════════════════════════
-- 25. PASSWORD_RESET_REQUESTS — Track password reset flow
-- ══════════════════════════════════════════════════════════════
CREATE TABLE IF NOT EXISTS password_reset_requests (
  id           UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  identifier   TEXT NOT NULL,                              -- email or phone used
  code         TEXT NOT NULL,
  expires_at   TIMESTAMPTZ NOT NULL,
  used         BOOLEAN NOT NULL DEFAULT false,
  used_at      TIMESTAMPTZ,
  created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_password_reset_user    ON password_reset_requests(user_id);
CREATE INDEX IF NOT EXISTS idx_password_reset_expires ON password_reset_requests(expires_at);


-- ══════════════════════════════════════════════════════════════
-- FUNCTIONS — Auto-update updated_at timestamp
-- ══════════════════════════════════════════════════════════════
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply auto-update trigger to all tables with updated_at
DO $$
DECLARE
  tbl TEXT;
BEGIN
  FOR tbl IN
    SELECT unnest(ARRAY[
      'users', 'groups', 'group_members', 'join_requests',
      'delete_requests', 'kyc_records', 'razorpay_orders'
    ])
  LOOP
    EXECUTE format(
      'DROP TRIGGER IF EXISTS trigger_update_%I_updated_at ON %I;
       CREATE TRIGGER trigger_update_%I_updated_at
         BEFORE UPDATE ON %I
         FOR EACH ROW
         EXECUTE FUNCTION update_updated_at_column();',
      tbl, tbl, tbl, tbl
    );
  END LOOP;
END
$$;


-- ══════════════════════════════════════════════════════════════
-- ROW LEVEL SECURITY (RLS) — Basic policies
-- ══════════════════════════════════════════════════════════════

-- Enable RLS on key tables
ALTER TABLE users              ENABLE ROW LEVEL SECURITY;
ALTER TABLE groups             ENABLE ROW LEVEL SECURITY;
ALTER TABLE group_members      ENABLE ROW LEVEL SECURITY;
ALTER TABLE bids               ENABLE ROW LEVEL SECURITY;
ALTER TABLE contributions      ENABLE ROW LEVEL SECURITY;
ALTER TABLE payments           ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions       ENABLE ROW LEVEL SECURITY;
ALTER TABLE alerts             ENABLE ROW LEVEL SECURITY;
ALTER TABLE chat_messages      ENABLE ROW LEVEL SECURITY;
ALTER TABLE kyc_records        ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications      ENABLE ROW LEVEL SECURITY;
ALTER TABLE login_events       ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_documents     ENABLE ROW LEVEL SECURITY;
ALTER TABLE utr_submissions    ENABLE ROW LEVEL SECURITY;

-- Users: can read their own profile
CREATE POLICY users_select_own ON users FOR SELECT USING (auth.uid() = id);
CREATE POLICY users_update_own ON users FOR UPDATE USING (auth.uid() = id);

-- Groups: members can see their groups
CREATE POLICY groups_select_members ON groups FOR SELECT USING (
  EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = id AND gm.user_id = auth.uid())
  OR created_by = auth.uid()
);

-- Group Members: can see co-members
CREATE POLICY group_members_select ON group_members FOR SELECT USING (
  EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = group_members.group_id AND gm.user_id = auth.uid())
);

-- Bids: group members can see bids
CREATE POLICY bids_select ON bids FOR SELECT USING (
  EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = bids.group_id AND gm.user_id = auth.uid())
);
CREATE POLICY bids_insert_own ON bids FOR INSERT WITH CHECK (user_id = auth.uid());

-- Contributions: group members can see
CREATE POLICY contributions_select ON contributions FOR SELECT USING (
  EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = contributions.group_id AND gm.user_id = auth.uid())
);

-- Payments: user can see their own
CREATE POLICY payments_select_own ON payments FOR SELECT USING (user_id = auth.uid());
CREATE POLICY payments_insert_own ON payments FOR INSERT WITH CHECK (user_id = auth.uid());

-- Transactions: user can see their own
CREATE POLICY transactions_select_own ON transactions FOR SELECT USING (user_id = auth.uid());

-- Alerts: group members can see
CREATE POLICY alerts_select ON alerts FOR SELECT USING (
  EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = alerts.group_id AND gm.user_id = auth.uid())
);

-- Chat messages: user can see their own
CREATE POLICY chat_messages_select_own ON chat_messages FOR SELECT USING (user_id = auth.uid());
CREATE POLICY chat_messages_insert_own ON chat_messages FOR INSERT WITH CHECK (user_id = auth.uid());

-- KYC: user can see their own
CREATE POLICY kyc_records_select_own ON kyc_records FOR SELECT USING (user_id = auth.uid());
CREATE POLICY kyc_records_upsert_own ON kyc_records FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY kyc_records_update_own ON kyc_records FOR UPDATE USING (user_id = auth.uid());

-- Notifications: user can see their own
CREATE POLICY notifications_select_own ON notifications FOR SELECT USING (user_id = auth.uid());
CREATE POLICY notifications_update_own ON notifications FOR UPDATE USING (user_id = auth.uid());

-- Login events: user can see their own
CREATE POLICY login_events_select_own ON login_events FOR SELECT USING (user_id = auth.uid());

-- Documents: user can manage their own
CREATE POLICY user_documents_select_own ON user_documents FOR SELECT USING (user_id = auth.uid());
CREATE POLICY user_documents_insert_own ON user_documents FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY user_documents_delete_own ON user_documents FOR DELETE USING (user_id = auth.uid());

-- UTR submissions: group members can see
CREATE POLICY utr_submissions_select ON utr_submissions FOR SELECT USING (
  EXISTS (SELECT 1 FROM group_members gm WHERE gm.group_id = utr_submissions.group_id AND gm.user_id = auth.uid())
);
CREATE POLICY utr_submissions_insert_own ON utr_submissions FOR INSERT WITH CHECK (user_id = auth.uid());


-- ══════════════════════════════════════════════════════════════
-- VIEWS — Convenience views for common queries
-- ══════════════════════════════════════════════════════════════

-- Dashboard summary per group
CREATE OR REPLACE VIEW group_dashboard AS
SELECT
  g.id AS group_id,
  g.name AS group_name,
  g.total_members,
  g.monthly_contribution,
  g.duration,
  g.total_amount,
  g.current_month,
  g.status,
  COUNT(DISTINCT gm.user_id) AS enrolled_members,
  COUNT(DISTINCT CASE WHEN c.status = 'paid' AND c.month = g.current_month THEN c.user_id END) AS paid_this_month,
  COUNT(DISTINCT CASE WHEN wa.month IS NOT NULL THEN wa.month END) AS months_completed,
  COALESCE(SUM(CASE WHEN c.status = 'paid' THEN c.amount END), 0) AS total_collected
FROM groups g
LEFT JOIN group_members gm ON gm.group_id = g.id AND gm.left_at IS NULL
LEFT JOIN contributions c ON c.group_id = g.id
LEFT JOIN winner_announcements wa ON wa.group_id = g.id
GROUP BY g.id;

-- Member payment status per month
CREATE OR REPLACE VIEW member_payment_status AS
SELECT
  gm.group_id,
  gm.user_id,
  gm.name AS member_name,
  g.current_month,
  gm.contributions_paid,
  g.monthly_contribution AS amount_due,
  CASE
    WHEN gm.contributions_paid >= g.current_month THEN 'up_to_date'
    WHEN gm.contributions_paid = g.current_month - 1 THEN 'due'
    ELSE 'overdue'
  END AS payment_status,
  gm.has_won_bid,
  gm.won_month
FROM group_members gm
JOIN groups g ON g.id = gm.group_id
WHERE gm.left_at IS NULL;


-- ══════════════════════════════════════════════════════════════
-- DONE ✓
-- ══════════════════════════════════════════════════════════════
