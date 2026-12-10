/**
 * aiApi.ts
 * --------
 * Thin client for the Supabase Edge Function AI proxy routes.
 * All calls go to our own backend — no external AI API URLs here.
 *
 * The Edge Function forwards to the local Python ML backend at 127.0.0.1:8000.
 */

import { projectId } from "/utils/supabase/info";

const BASE = `https://${projectId}.supabase.co/functions/v1/make-server-ca64c5bf`;

function headers(token: string) {
  return { "Content-Type": "application/json", Authorization: `Bearer ${token}` };
}

async function post<T>(path: string, body: unknown, token: string): Promise<T> {
  const res = await fetch(`${BASE}${path}`, {
    method: "POST",
    headers: headers(token),
    body: JSON.stringify(body),
  });
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || `AI request failed (${res.status})`);
  return data as T;
}

async function get<T>(path: string, token: string): Promise<T> {
  const res = await fetch(`${BASE}${path}`, { headers: headers(token) });
  const data = await res.json();
  if (!res.ok) throw new Error(data.error || `AI request failed (${res.status})`);
  return data as T;
}

// ── Types ─────────────────────────────────────────────────────────────────

export interface KycQualityResult {
  label: "clear" | "blurry" | "dark" | "cropped";
  confidence: number;
  issue: string | null;
  colour: string;
  probabilities: Record<string, number>;
  features: Record<string, number>;
  model: string;
  stored?: boolean;
  error?: string;
}

export interface KycTamperingResult {
  label: "genuine" | "suspicious";
  anomaly_score: number;
  ela_features: Record<string, number>;
  message: string;
  disclaimer: string;
  model: string;
  stored?: boolean;
  error?: string;
}

export interface KycDuplicateResult {
  is_duplicate: boolean;
  needs_review: boolean;
  top_matches: Array<{
    user_id: string; doc_type: string;
    cosine_similarity: number; phash_similarity: number;
    phash_hamming: number; combined_score: number; is_duplicate: boolean;
  }>;
  note: string;
  stored?: boolean;
  error?: string;
}

export interface KycOcrResult {
  ocr_available: boolean;
  field_checks: Record<string, { found: boolean; score: number; note: string }>;
  mismatches: string[];
  overall_consistent: boolean | null;
  confidence: number | null;
  note: string;
  stored?: boolean;
  error?: string;
}

export interface KycFullResult {
  quality: KycQualityResult;
  tampering: KycTamperingResult;
  duplicate: KycDuplicateResult;
  ocr: KycOcrResult;
  overall: "pass" | "review" | "flag";
  stored: boolean;
  error?: string;
}

export interface FraudResult {
  label: "normal" | "suspicious" | "high_priority_review";
  confidence: number;
  anomaly_score: number;
  probabilities: Record<string, number>;
  colour: string;
  message: string;
  feature_values: Record<string, number>;
  ethical_note: string;
  stored?: boolean;
  error?: string;
}

export interface FinancialResult {
  label: "affordable" | "needs_financial_review" | "potential_financial_pressure";
  confidence: number;
  probabilities: Record<string, number>;
  colour: string;
  message: string;
  factors: Array<{
    feature: string; value: number; importance: number; interpretation: string;
  }>;
  derived_values: {
    disposable_income: number; debt_to_income_ratio: number;
    expense_to_income_ratio: number; savings_buffer_months: number;
  };
  disclaimer: string;
  stored?: boolean;
  error?: string;
}

export interface AiDashboardData {
  kyc: {
    total: number; pass: number; review: number; flag: number;
    blurry: number; dark: number; cropped: number; tampered: number; duplicates: number;
  };
  fraud: {
    total: number; normal: number; suspicious: number;
    high_priority: number; unacknowledged: number;
  };
  financial: {
    total: number; affordable: number; needs_review: number;
    pressure: number; unacknowledged: number;
  };
}

export interface AiHealth {
  status: "ok" | "partial" | "unavailable";
  models_loaded?: Record<string, boolean>;
  note?: string;
}

// ── API calls ──────────────────────────────────────────────────────────────

export const aiApi = {
  health: (token: string) =>
    get<AiHealth>("/ai/health", token),

  kycQuality: (token: string, imageBase64: string, docType: string, targetUserId?: string) =>
    post<KycQualityResult>("/ai/kyc/quality", { imageBase64, docType, targetUserId }, token),

  kycTampering: (token: string, imageBase64: string, docType: string, targetUserId?: string) =>
    post<KycTamperingResult>("/ai/kyc/tampering", { imageBase64, docType, targetUserId }, token),

  kycDuplicate: (token: string, imageBase64: string, docType: string, targetUserId?: string) =>
    post<KycDuplicateResult>("/ai/kyc/duplicate", { imageBase64, docType, targetUserId }, token),

  kycOcr: (token: string, imageBase64: string, docType: string, targetUserId?: string) =>
    post<KycOcrResult>("/ai/kyc/ocr", { imageBase64, docType, targetUserId }, token),

  kycFullAnalysis: (token: string, imageBase64: string, docType: string, targetUserId?: string) =>
    post<KycFullResult>("/ai/kyc/full-analysis", { imageBase64, docType, targetUserId }, token),

  kycResults: (token: string, targetUserId: string) =>
    get<{ results: any[] }>(`/ai/kyc/results/${targetUserId}`, token),

  fraudAnalyse: (
    token: string,
    input: {
      userId: string; groupId: string; bidId?: string;
      monthly_contribution: number; bid_amount: number; group_avg_bid: number;
      bids_this_month?: number; total_bids_lifetime?: number;
      months_since_last_win?: number; contribution_gap_months?: number;
      late_payment_ratio?: number; avg_days_late?: number;
      bid_timing_hour?: number; unique_bid_partners?: number;
      same_hour_bids_in_group?: number; account_age_months?: number;
      kyc_verified?: number;
    }
  ) => post<FraudResult>("/ai/fraud/analyse", input, token),

  fraudAlerts: (token: string, groupId?: string) =>
    get<{ alerts: any[] }>(`/ai/fraud/alerts${groupId ? `?groupId=${groupId}` : ""}`, token),

  fraudAcknowledge: (token: string, alertId: string, note?: string) =>
    post<{ success: boolean }>(`/ai/fraud/alerts/${alertId}/acknowledge`, { note }, token),

  financialAssess: (
    token: string,
    input: {
      monthly_income: number; monthly_expenses: number;
      existing_commitments: number; contribution_amount: number;
      bid_discount: number; remaining_months: number;
      groupId?: string; saveResult?: boolean;
    }
  ) => post<FinancialResult>("/ai/financial/assess", input, token),

  dashboard: (token: string) =>
    get<AiDashboardData>("/ai/dashboard", token),
};
