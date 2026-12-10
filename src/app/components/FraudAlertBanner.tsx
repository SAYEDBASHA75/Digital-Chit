/**
 * FraudAlertBanner.tsx
 * ---------------------
 * Shows AI fraud risk indicators for a member's bid in ChitGroupDetails.
 * Visible to admins only. Never shown to the member being analysed.
 *
 * Predictions are advisory — no member is accused or penalised automatically.
 */

import { useState } from "react";
import { AlertTriangle, ShieldAlert, CheckCircle2, Loader2, ChevronDown, ChevronUp, Info, Sparkles } from "lucide-react";
import { aiApi, type FraudResult } from "../lib/aiApi";
interface FraudAlertBannerProps {
  accessToken: string;
  userId: string;
  groupId: string;
  bidId?: string;
  monthlyContribution: number;
  bidAmount: number;
  groupAvgBid: number;
  bidsThisMonth?: number;
  totalBidsLifetime?: number;
  monthsSinceLastWin?: number;
  contributionGapMonths?: number;
  latePaymentRatio?: number;
  avgDaysLate?: number;
  bidTimingHour?: number;
  uniqueBidPartners?: number;
  sameHourBidsInGroup?: number;
  accountAgeMonths?: number;
  kycVerified?: boolean;
}

const LABEL_CFG = {
  normal: {
    label: "No Unusual Patterns",
    bg: "bg-green-50 border-green-200", colour: "text-green-700",
    Icon: CheckCircle2,
  },
  suspicious: {
    label: "Suspicious Patterns Detected",
    bg: "bg-yellow-50 border-yellow-200", colour: "text-yellow-700",
    Icon: AlertTriangle,
  },
  high_priority_review: {
    label: "High-Priority Review Flag",
    bg: "bg-red-50 border-red-200", colour: "text-red-700",
    Icon: ShieldAlert,
  },
};

export function FraudAlertBanner({
  accessToken, userId, groupId, bidId,
  monthlyContribution, bidAmount, groupAvgBid,
  bidsThisMonth = 1, totalBidsLifetime = 1,
  monthsSinceLastWin = 99, contributionGapMonths = 0,
  latePaymentRatio = 0, avgDaysLate = 0,
  bidTimingHour = 12, uniqueBidPartners = 0,
  sameHourBidsInGroup = 0, accountAgeMonths = 12,
  kycVerified = true,
}: FraudAlertBannerProps) {
  const [loading, setLoading]   = useState(false);
  const [result, setResult]     = useState<FraudResult | null>(null);
  const [error, setError]       = useState<string | null>(null);
  const [expanded, setExpanded] = useState(false);
  const [ran, setRan]           = useState(false);

  const runCheck = async () => {
    setLoading(true);
    setError(null);
    try {
      const r = await aiApi.fraudAnalyse(accessToken, {
        userId, groupId, bidId,
        monthly_contribution:    monthlyContribution,
        bid_amount:              bidAmount,
        group_avg_bid:           groupAvgBid,
        bids_this_month:         bidsThisMonth,
        total_bids_lifetime:     totalBidsLifetime,
        months_since_last_win:   monthsSinceLastWin,
        contribution_gap_months: contributionGapMonths,
        late_payment_ratio:      latePaymentRatio,
        avg_days_late:           avgDaysLate,
        bid_timing_hour:         bidTimingHour,
        unique_bid_partners:     uniqueBidPartners,
        same_hour_bids_in_group: sameHourBidsInGroup,
        account_age_months:      accountAgeMonths,
        kyc_verified:            kycVerified ? 1 : 0,
      });
      setResult(r);
      setRan(true);
    } catch (e: any) {
      setError(e.message || "Fraud check failed");
    } finally {
      setLoading(false);
    }
  };

  if (!ran && !loading) {
    return (
      <button
        onClick={runCheck}
        className="text-xs flex items-center gap-1.5 text-muted-foreground hover:text-foreground transition-colors"
      >
        <Sparkles className="size-3 text-purple-400" />
        Run AI fraud check
      </button>
    );
  }

  if (loading) {
    return (
      <div className="flex items-center gap-1.5 text-xs text-muted-foreground">
        <Loader2 className="size-3 animate-spin" />
        AI analysing bid pattern…
      </div>
    );
  }

  if (error) {
    return (
      <div className="flex items-center gap-1.5 text-xs text-muted-foreground">
        <Info className="size-3" />
        AI unavailable: {error}
      </div>
    );
  }

  if (!result) return null;

  const label = result.label as keyof typeof LABEL_CFG;
  const cfg   = LABEL_CFG[label] ?? LABEL_CFG.suspicious;
  const { Icon } = cfg;

  return (
    <div className={`rounded-md border px-3 py-2 ${cfg.bg}`}>
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-2">
          <Icon className={`size-3.5 shrink-0 ${cfg.colour}`} />
          <span className={`text-xs font-semibold ${cfg.colour}`}>{cfg.label}</span>
          <span className="text-[10px] text-muted-foreground">
            (confidence {(result.confidence * 100).toFixed(0)}%)
          </span>
        </div>
        <button
          onClick={() => setExpanded(v => !v)}
          className="text-muted-foreground hover:text-foreground p-0.5"
        >
          {expanded ? <ChevronUp className="size-3" /> : <ChevronDown className="size-3" />}
        </button>
      </div>

      {result.label !== "normal" && (
        <p className="text-xs mt-1 text-yellow-800">{result.message}</p>
      )}

      {expanded && (
        <div className="mt-2 space-y-1.5 border-t pt-2">
          <div className="flex flex-wrap gap-1.5">
            {Object.entries(result.probabilities ?? {}).map(([k, v]) => (
              <span key={k} className="text-[10px] bg-white/70 border rounded px-1.5 py-0.5">
                {k.replace(/_/g, " ")}: {((v as number) * 100).toFixed(1)}%
              </span>
            ))}
          </div>
          <div className="text-[10px] text-muted-foreground">
            Anomaly score: {((result.anomaly_score ?? 0) * 100).toFixed(1)}%
          </div>
          {/* Key features */}
          <div className="text-[10px] text-muted-foreground grid grid-cols-2 gap-x-3 gap-y-0.5">
            {Object.entries(result.feature_values ?? {}).slice(0, 6).map(([k, v]) => (
              <span key={k}>{k.replace(/_/g, " ")}: {typeof v === "number" ? v.toFixed(2) : v}</span>
            ))}
          </div>
          <p className="text-[10px] italic text-muted-foreground border-t pt-1.5">
            {result.ethical_note}
          </p>
        </div>
      )}
    </div>
  );
}
