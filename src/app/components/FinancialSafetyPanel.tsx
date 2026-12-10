/**
 * FinancialSafetyPanel.tsx
 * -------------------------
 * Self-service financial affordability checker.
 * Member enters their income/expenses and the AI gives an advisory assessment
 * before they confirm a bid or join a chit group.
 *
 * NOT certified financial advice. Never used to automatically block a member.
 */

import { useState } from "react";
import {
  TrendingUp, AlertTriangle, XCircle, Loader2, Sparkles,
  ChevronDown, ChevronUp, IndianRupee, Info, CheckCircle2,
} from "lucide-react";
import { Button } from "./ui/button";
import { Input } from "./ui/input";
import { Card, CardContent, CardHeader, CardTitle } from "./ui/card";
import { aiApi, type FinancialResult } from "../lib/aiApi";

interface FinancialSafetyPanelProps {
  accessToken: string;
  contributionAmount: number;   // pre-filled from group
  bidDiscount?: number;
  remainingMonths?: number;
  groupId?: string;
}

const LABEL_CFG = {
  affordable: {
    label: "Looks Affordable",
    bg: "bg-green-50 border-green-200", colour: "text-green-700",
    Icon: CheckCircle2,
  },
  needs_financial_review: {
    label: "Consider Reviewing Your Finances",
    bg: "bg-yellow-50 border-yellow-200", colour: "text-yellow-700",
    Icon: AlertTriangle,
  },
  potential_financial_pressure: {
    label: "Possible Financial Pressure",
    bg: "bg-red-50 border-red-200", colour: "text-red-700",
    Icon: XCircle,
  },
};

export function FinancialSafetyPanel({
  accessToken, contributionAmount, bidDiscount = 0,
  remainingMonths = 12, groupId,
}: FinancialSafetyPanelProps) {
  const [open, setOpen]       = useState(false);
  const [loading, setLoading] = useState(false);
  const [result, setResult]   = useState<FinancialResult | null>(null);
  const [error, setError]     = useState<string | null>(null);
  const [expanded, setExpanded] = useState(false);

  const [income,    setIncome]    = useState("");
  const [expenses,  setExpenses]  = useState("");
  const [commits,   setCommits]   = useState("0");
  const [bidDisc,   setBidDisc]   = useState(String(bidDiscount));

  const run = async () => {
    const inc = parseFloat(income);
    const exp = parseFloat(expenses);
    const com = parseFloat(commits) || 0;
    const bd  = parseFloat(bidDisc)  || 0;

    if (!inc || !exp) {
      setError("Please enter your monthly income and expenses.");
      return;
    }
    setLoading(true);
    setError(null);
    try {
      const r = await aiApi.financialAssess(accessToken, {
        monthly_income:        inc,
        monthly_expenses:      exp,
        existing_commitments:  com,
        contribution_amount:   contributionAmount,
        bid_discount:          bd,
        remaining_months:      remainingMonths,
        groupId,
        saveResult:            true,
      });
      setResult(r);
    } catch (e: any) {
      setError(e.message || "Assessment failed");
    } finally {
      setLoading(false);
    }
  };

  if (!open) {
    return (
      <button
        onClick={() => setOpen(true)}
        className="flex items-center gap-1.5 text-xs text-muted-foreground hover:text-foreground transition-colors"
      >
        <Sparkles className="size-3 text-purple-400" />
        Check affordability with AI
      </button>
    );
  }

  const label = result?.label as keyof typeof LABEL_CFG | undefined;
  const cfg   = label ? LABEL_CFG[label] : null;

  return (
    <Card className="mt-2 border-purple-200 bg-purple-50/30">
      <CardHeader className="pb-2 pt-3 px-3">
        <CardTitle className="text-sm flex items-center gap-2">
          <Sparkles className="size-4 text-purple-500" />
          AI Financial Safety Check
          <span className="text-xs font-normal text-muted-foreground">(advisory — not financial advice)</span>
        </CardTitle>
      </CardHeader>
      <CardContent className="px-3 pb-3 space-y-3">
        {!result ? (
          <>
            <div className="grid grid-cols-2 gap-2">
              <div>
                <label className="text-xs font-medium mb-1 block">Monthly Income (₹)</label>
                <div className="relative">
                  <IndianRupee className="absolute left-2.5 top-1/2 -translate-y-1/2 size-3.5 text-muted-foreground" />
                  <Input
                    type="number" placeholder="e.g. 50000"
                    value={income} onChange={e => setIncome(e.target.value)}
                    className="pl-7 h-8 text-sm"
                  />
                </div>
              </div>
              <div>
                <label className="text-xs font-medium mb-1 block">Monthly Expenses (₹)</label>
                <div className="relative">
                  <IndianRupee className="absolute left-2.5 top-1/2 -translate-y-1/2 size-3.5 text-muted-foreground" />
                  <Input
                    type="number" placeholder="e.g. 25000"
                    value={expenses} onChange={e => setExpenses(e.target.value)}
                    className="pl-7 h-8 text-sm"
                  />
                </div>
              </div>
              <div>
                <label className="text-xs font-medium mb-1 block">Other EMIs/Loans (₹)</label>
                <div className="relative">
                  <IndianRupee className="absolute left-2.5 top-1/2 -translate-y-1/2 size-3.5 text-muted-foreground" />
                  <Input
                    type="number" placeholder="0"
                    value={commits} onChange={e => setCommits(e.target.value)}
                    className="pl-7 h-8 text-sm"
                  />
                </div>
              </div>
              <div>
                <label className="text-xs font-medium mb-1 block">Bid Discount Amount (₹)</label>
                <div className="relative">
                  <IndianRupee className="absolute left-2.5 top-1/2 -translate-y-1/2 size-3.5 text-muted-foreground" />
                  <Input
                    type="number" placeholder="0"
                    value={bidDisc} onChange={e => setBidDisc(e.target.value)}
                    className="pl-7 h-8 text-sm"
                  />
                </div>
              </div>
            </div>

            <div className="text-xs text-muted-foreground bg-muted/50 rounded p-2">
              <strong>Chit contribution:</strong> ₹{contributionAmount.toLocaleString()} / month
              &nbsp;·&nbsp; <strong>Remaining months:</strong> {remainingMonths}
            </div>

            {error && (
              <p className="text-xs text-red-600 flex items-center gap-1">
                <Info className="size-3" /> {error}
              </p>
            )}

            <div className="flex gap-2">
              <Button size="sm" onClick={run} disabled={loading} className="h-8 text-xs gap-1.5">
                {loading ? <><Loader2 className="size-3 animate-spin" />Checking…</> : <><Sparkles className="size-3" />Check Now</>}
              </Button>
              <Button size="sm" variant="ghost" onClick={() => setOpen(false)} className="h-8 text-xs">
                Cancel
              </Button>
            </div>
          </>
        ) : (
          <>
            {/* Result */}
            <div className={`rounded-md border p-3 ${cfg?.bg ?? ""}`}>
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-2">
                  {cfg && <cfg.Icon className={`size-4 shrink-0 ${cfg.colour}`} />}
                  <span className={`text-sm font-semibold ${cfg?.colour ?? ""}`}>{cfg?.label}</span>
                  <span className="text-xs text-muted-foreground">({(result.confidence * 100).toFixed(0)}% confidence)</span>
                </div>
                <button onClick={() => setExpanded(v => !v)} className="text-muted-foreground p-0.5">
                  {expanded ? <ChevronUp className="size-4" /> : <ChevronDown className="size-4" />}
                </button>
              </div>
              <p className="text-xs mt-1">{result.message}</p>
            </div>

            {/* Derived values */}
            <div className="grid grid-cols-2 gap-1.5 text-xs">
              <div className="bg-white/60 border rounded p-2">
                <p className="text-muted-foreground">Disposable income</p>
                <p className="font-semibold">₹{result.derived_values.disposable_income.toLocaleString("en-IN", { maximumFractionDigits: 0 })}</p>
              </div>
              <div className="bg-white/60 border rounded p-2">
                <p className="text-muted-foreground">Debt-to-income ratio</p>
                <p className="font-semibold">{(result.derived_values.debt_to_income_ratio * 100).toFixed(1)}%</p>
              </div>
              <div className="bg-white/60 border rounded p-2">
                <p className="text-muted-foreground">Expense ratio</p>
                <p className="font-semibold">{(result.derived_values.expense_to_income_ratio * 100).toFixed(1)}%</p>
              </div>
              <div className="bg-white/60 border rounded p-2">
                <p className="text-muted-foreground">Savings buffer</p>
                <p className="font-semibold">{result.derived_values.savings_buffer_months.toFixed(1)} months</p>
              </div>
            </div>

            {/* Top factors */}
            {expanded && result.factors?.length > 0 && (
              <div className="space-y-1">
                <p className="text-xs font-semibold text-muted-foreground">Key factors influencing this assessment:</p>
                {result.factors.slice(0, 4).map((f, i) => (
                  <div key={i} className="flex items-start gap-2 text-xs bg-white/50 rounded p-1.5 border">
                    <div className="w-16 shrink-0">
                      <div className="h-1.5 rounded bg-muted overflow-hidden">
                        <div
                          className="h-full bg-purple-400 rounded"
                          style={{ width: `${Math.min(100, f.importance * 500)}%` }}
                        />
                      </div>
                    </div>
                    <span>{f.interpretation}</span>
                  </div>
                ))}
              </div>
            )}

            {/* Disclaimer */}
            <p className="text-[11px] italic text-muted-foreground border-t pt-2">
              {result.disclaimer}
            </p>

            <Button
              size="sm" variant="outline"
              onClick={() => { setResult(null); setExpanded(false); }}
              className="h-7 text-xs"
            >
              Check Again
            </Button>
          </>
        )}
      </CardContent>
    </Card>
  );
}
