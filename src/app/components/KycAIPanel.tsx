/**
 * KycAIPanel.tsx
 * ---------------
 * Shows the AI analysis result for a single KYC document upload.
 * Triggered automatically after a document is uploaded in KycPage.
 * Displays quality, tampering, duplicate, and OCR consistency results.
 *
 * This panel is READ-ONLY — it shows AI output and never modifies KYC data.
 */

import { useState } from "react";
import {
  CheckCircle2, AlertTriangle, XCircle, Loader2,
  ChevronDown, ChevronUp, Sparkles, Info,
} from "lucide-react";
import { Card, CardContent } from "./ui/card";
import { Badge } from "./ui/badge";
import { Button } from "./ui/button";
import { aiApi, type KycFullResult } from "../lib/aiApi";

interface KycAIPanelProps {
  accessToken: string;
  imageBase64: string;      // base64 of the uploaded document
  docType: string;
  targetUserId?: string;    // admin reviewing another user's doc
  onAnalysisDone?: (result: KycFullResult) => void;
}

const OVERALL_CFG = {
  pass:   { label: "AI Check Passed",          colour: "text-green-700",  bg: "bg-green-50 border-green-200",  Icon: CheckCircle2 },
  review: { label: "AI Flagged for Review",    colour: "text-yellow-700", bg: "bg-yellow-50 border-yellow-200", Icon: AlertTriangle },
  flag:   { label: "AI Alert — Needs Attention", colour: "text-red-700",  bg: "bg-red-50 border-red-200",      Icon: XCircle },
};

const QUALITY_LABEL: Record<string, string> = {
  clear:   "Clear",
  blurry:  "Blurry",
  dark:    "Too Dark",
  cropped: "Cropped",
};

function Pill({ ok, label }: { ok: boolean | null; label: string }) {
  if (ok === null) return <span className="text-xs text-muted-foreground">{label}: N/A</span>;
  return (
    <span className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-xs font-medium border ${
      ok ? "bg-green-50 text-green-700 border-green-200" : "bg-red-50 text-red-700 border-red-200"
    }`}>
      {ok ? <CheckCircle2 className="size-3" /> : <XCircle className="size-3" />}
      {label}
    </span>
  );
}

export function KycAIPanel({ accessToken, imageBase64, docType, targetUserId, onAnalysisDone }: KycAIPanelProps) {
  const [loading, setLoading] = useState(false);
  const [result, setResult]   = useState<KycFullResult | null>(null);
  const [error, setError]     = useState<string | null>(null);
  const [expanded, setExpanded] = useState(false);
  const [ran, setRan]         = useState(false);

  const runAnalysis = async () => {
    setLoading(true);
    setError(null);
    try {
      const r = await aiApi.kycFullAnalysis(accessToken, imageBase64, docType, targetUserId);
      setResult(r);
      setRan(true);
      onAnalysisDone?.(r);
    } catch (e: any) {
      setError(e.message || "AI analysis failed");
    } finally {
      setLoading(false);
    }
  };

  if (!ran && !loading) {
    return (
      <div className="mt-2">
        <Button
          size="sm"
          variant="outline"
          onClick={runAnalysis}
          className="gap-2 text-xs h-8"
        >
          <Sparkles className="size-3.5 text-purple-500" />
          Run AI Document Check
        </Button>
      </div>
    );
  }

  if (loading) {
    return (
      <div className="mt-2 flex items-center gap-2 text-sm text-muted-foreground">
        <Loader2 className="size-4 animate-spin" />
        Analysing document with local AI…
      </div>
    );
  }

  if (error) {
    return (
      <div className="mt-2 p-2 rounded-md bg-muted text-xs text-muted-foreground flex items-start gap-2">
        <Info className="size-3.5 mt-0.5 shrink-0" />
        <span>AI check unavailable: {error}. The AI backend may not be running.</span>
      </div>
    );
  }

  if (!result) return null;

  const overall = result.overall ?? "review";
  const cfg     = OVERALL_CFG[overall] ?? OVERALL_CFG.review;
  const { Icon } = cfg;

  const q = result.quality   ?? {};
  const t = result.tampering ?? {};
  const d = result.duplicate ?? {};
  const o = result.ocr       ?? {};

  return (
    <div className={`mt-2 rounded-lg border p-3 ${cfg.bg}`}>
      {/* Header */}
      <div className="flex items-center justify-between gap-2">
        <div className="flex items-center gap-2">
          <Icon className={`size-4 shrink-0 ${cfg.colour}`} />
          <span className={`text-sm font-semibold ${cfg.colour}`}>{cfg.label}</span>
          <span className="text-xs text-muted-foreground">(Local AI — no cloud service)</span>
        </div>
        <button
          onClick={() => setExpanded(v => !v)}
          className="text-muted-foreground hover:text-foreground p-1"
          aria-label="Toggle details"
        >
          {expanded ? <ChevronUp className="size-4" /> : <ChevronDown className="size-4" />}
        </button>
      </div>

      {/* Quick summary pills */}
      <div className="flex flex-wrap gap-1.5 mt-2">
        <Pill ok={q.label === "clear"} label={`Quality: ${QUALITY_LABEL[q.label ?? ""] ?? q.label ?? "?"}`} />
        <Pill ok={t.label === "genuine" || t.label == null} label={`Tampering: ${t.label === "genuine" ? "None detected" : "Suspicious"}`} />
        <Pill ok={!d.is_duplicate} label={d.is_duplicate ? "Duplicate detected" : "No duplicate"} />
        {o.ocr_available && <Pill ok={o.overall_consistent !== false} label={`OCR: ${o.overall_consistent === false ? "Mismatch" : "Consistent"}`} />}
      </div>

      {/* Issue message */}
      {q.issue && (
        <p className="mt-1.5 text-xs text-yellow-800">{q.issue}</p>
      )}
      {t.label === "suspicious" && (
        <p className="mt-1 text-xs text-red-700">{t.message}</p>
      )}
      {d.is_duplicate && (
        <p className="mt-1 text-xs text-red-700">This document appears similar to one already uploaded. Administrator review required.</p>
      )}
      {d.needs_review && !d.is_duplicate && (
        <p className="mt-1 text-xs text-yellow-700">Possible visual similarity to an existing document. Administrator review recommended.</p>
      )}

      {/* Expanded details */}
      {expanded && (
        <div className="mt-3 space-y-2 border-t pt-3">
          {/* Quality details */}
          <div>
            <p className="text-xs font-semibold text-muted-foreground mb-1">Document Quality</p>
            <div className="flex flex-wrap gap-2">
              {Object.entries(q.probabilities ?? {}).map(([label, prob]) => (
                <span key={label} className="text-xs bg-white/60 border rounded px-1.5 py-0.5">
                  {label}: {((prob as number) * 100).toFixed(1)}%
                </span>
              ))}
            </div>
          </div>

          {/* Tampering details */}
          <div>
            <p className="text-xs font-semibold text-muted-foreground mb-1">Tampering Detection (ELA)</p>
            <p className="text-xs">Anomaly score: {((t.anomaly_score ?? 0) * 100).toFixed(1)}%</p>
            {t.disclaimer && <p className="text-xs text-muted-foreground mt-0.5 italic">{t.disclaimer}</p>}
          </div>

          {/* OCR details */}
          {o.ocr_available && o.field_checks && Object.keys(o.field_checks).length > 0 && (
            <div>
              <p className="text-xs font-semibold text-muted-foreground mb-1">OCR Consistency</p>
              {Object.entries(o.field_checks).map(([field, check]: [string, any]) => (
                <div key={field} className="flex items-center gap-1.5 text-xs">
                  {check.found
                    ? <CheckCircle2 className="size-3 text-green-600 shrink-0" />
                    : <XCircle className="size-3 text-red-500 shrink-0" />}
                  <span>{field.replace(/_/g, " ")}: {check.note}</span>
                </div>
              ))}
            </div>
          )}

          {/* Disclaimer */}
          <p className="text-[11px] text-muted-foreground italic border-t pt-2 mt-2">
            AI analysis is generated by locally trained models using synthetic training data.
            Results are advisory only. All flagged documents require human administrator review.
            This system does not conclusively authenticate government identity documents.
          </p>
        </div>
      )}
    </div>
  );
}
