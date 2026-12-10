/**
 * AIDashboardPage.tsx
 * --------------------
 * Admin-only AI monitoring dashboard.
 * Shows aggregate stats across all three AI modules and lists
 * unacknowledged fraud alerts.
 *
 * No member personal data is exposed beyond what admins already see
 * in the standard admin-members panel.
 */

import { useState, useEffect, useCallback } from "react";
import {
  Sparkles, AlertTriangle, ShieldAlert, CheckCircle2,
  RefreshCw, Loader2, FileSearch,
  IndianRupee, XCircle, Info, Shield, Check,
} from "lucide-react";
import { Card, CardContent, CardHeader, CardTitle } from "../ui/card";
import { Button } from "../ui/button";
import { aiApi, type AiDashboardData } from "../../lib/aiApi";

interface AIDashboardPageProps { accessToken: string; }

function StatCard({
  title, value, sub, icon: Icon, colour,
}: { title: string; value: number | string; sub?: string; icon: React.ElementType; colour: string }) {
  return (
    <Card>
      <CardContent className="pt-4 pb-4">
        <div className="flex items-center gap-3">
          <div className={`p-2.5 rounded-lg ${colour}`}>
            <Icon className="size-5 text-white" />
          </div>
          <div>
            <p className="text-xs text-muted-foreground">{title}</p>
            <p className="text-2xl font-bold leading-none">{value}</p>
            {sub && <p className="text-xs text-muted-foreground mt-0.5">{sub}</p>}
          </div>
        </div>
      </CardContent>
    </Card>
  );
}

function PieBar({ pass, review, flag, total }: { pass: number; review: number; flag: number; total: number }) {
  if (total === 0) return <p className="text-sm text-muted-foreground">No data yet</p>;
  const pct = (n: number) => Math.round((n / total) * 100);
  return (
    <div className="space-y-1.5 mt-2">
      <div>
        <div className="flex justify-between text-xs mb-0.5">
          <span className="text-green-700">Passed</span>
          <span>{pass} ({pct(pass)}%)</span>
        </div>
        <div className="h-2 rounded bg-muted overflow-hidden">
          <div className="h-full bg-green-500 rounded" style={{ width: `${pct(pass)}%` }} />
        </div>
      </div>
      <div>
        <div className="flex justify-between text-xs mb-0.5">
          <span className="text-yellow-700">Review</span>
          <span>{review} ({pct(review)}%)</span>
        </div>
        <div className="h-2 rounded bg-muted overflow-hidden">
          <div className="h-full bg-yellow-500 rounded" style={{ width: `${pct(review)}%` }} />
        </div>
      </div>
      <div>
        <div className="flex justify-between text-xs mb-0.5">
          <span className="text-red-700">Flagged</span>
          <span>{flag} ({pct(flag)}%)</span>
        </div>
        <div className="h-2 rounded bg-muted overflow-hidden">
          <div className="h-full bg-red-500 rounded" style={{ width: `${pct(flag)}%` }} />
        </div>
      </div>
    </div>
  );
}

function FraudAlertRow({
  alert, onAcknowledge,
}: { alert: any; onAcknowledge: (id: string) => void }) {
  const LABEL_CFG: Record<string, string> = {
    suspicious:            "bg-yellow-100 text-yellow-700 border-yellow-200",
    high_priority_review:  "bg-red-100 text-red-700 border-red-200",
    normal:                "bg-green-100 text-green-700 border-green-200",
  };
  const cls = LABEL_CFG[alert.fraud_label] ?? LABEL_CFG.suspicious;

  return (
    <div className={`rounded-lg border p-3 ${alert.acknowledged ? "opacity-60" : ""}`}>
      <div className="flex items-start justify-between gap-2">
        <div className="flex-1 min-w-0">
          <div className="flex items-center gap-2 flex-wrap">
            <span className={`text-xs font-semibold px-2 py-0.5 rounded-full border ${cls}`}>
              {alert.fraud_label.replace(/_/g, " ")}
            </span>
            <span className="text-xs text-muted-foreground">
              {alert.users?.name ?? "Unknown member"}
            </span>
            <span className="text-xs text-muted-foreground">
              Confidence: {((alert.fraud_confidence ?? 0) * 100).toFixed(0)}%
            </span>
          </div>
          <p className="text-xs text-muted-foreground mt-1">
            {new Date(alert.created_at).toLocaleDateString("en-IN", {
              day: "2-digit", month: "short", year: "numeric",
              hour: "2-digit", minute: "2-digit",
            })}
          </p>
          {alert.acknowledged && alert.admin_note && (
            <p className="text-xs italic text-muted-foreground mt-0.5">Note: {alert.admin_note}</p>
          )}
        </div>
        {!alert.acknowledged && (
          <Button
            size="sm"
            variant="outline"
            onClick={() => onAcknowledge(alert.id)}
            className="h-7 text-xs gap-1 shrink-0"
          >
            <Check className="size-3" />
            Acknowledge
          </Button>
        )}
        {alert.acknowledged && (
          <span className="text-xs text-green-600 flex items-center gap-1 shrink-0">
            <CheckCircle2 className="size-3" /> Reviewed
          </span>
        )}
      </div>

      {/* Ethical note */}
      <p className="text-[10px] text-muted-foreground mt-1.5 italic">
        AI flags are advisory only. No action should be taken against a member solely on this prediction.
      </p>
    </div>
  );
}

export function AIDashboardPage({ accessToken }: AIDashboardPageProps) {
  const [loading,     setLoading]     = useState(true);
  const [aiHealth,    setAiHealth]    = useState<{ status: string; models_loaded?: Record<string,boolean> } | null>(null);
  const [dashboard,   setDashboard]   = useState<AiDashboardData | null>(null);
  const [alerts,      setAlerts]      = useState<any[]>([]);
  const [alertsLoad,  setAlertsLoad]  = useState(false);
  const [error,       setError]       = useState<string | null>(null);
  const [ackLoading,  setAckLoading]  = useState<string | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const [health, dash, alertData] = await Promise.all([
        aiApi.health(accessToken).catch(() => ({ status: "unavailable" as const })),
        aiApi.dashboard(accessToken).catch(() => null),
        aiApi.fraudAlerts(accessToken).catch(() => ({ alerts: [] })),
      ]);
      setAiHealth(health);
      setDashboard(dash);
      setAlerts(alertData.alerts ?? []);
    } catch (e: any) {
      setError(e.message || "Failed to load AI dashboard");
    } finally {
      setLoading(false);
    }
  }, [accessToken]);

  useEffect(() => { load(); }, [load]);

  const acknowledge = async (alertId: string) => {
    setAckLoading(alertId);
    try {
      await aiApi.fraudAcknowledge(accessToken, alertId, "Reviewed by administrator");
      setAlerts(prev => prev.map(a => a.id === alertId ? { ...a, acknowledged: true, admin_note: "Reviewed by administrator" } : a));
    } catch {}
    finally { setAckLoading(null); }
  };

  const unackAlerts = alerts.filter(a => !a.acknowledged);

  if (loading) {
    return (
      <div className="flex items-center gap-2 text-muted-foreground p-6">
        <Loader2 className="size-5 animate-spin" />
        Loading AI dashboard…
      </div>
    );
  }

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between flex-wrap gap-3">
        <div>
          <h2 className="text-lg font-bold flex items-center gap-2">
            <Sparkles className="size-5 text-purple-500" />
            AI Monitoring Dashboard
          </h2>
          <p className="text-sm text-muted-foreground">
            Advisory AI insights — human review required for all flags
          </p>
        </div>
        <Button variant="outline" size="sm" onClick={load} className="gap-2">
          <RefreshCw className="size-3.5" />
          Refresh
        </Button>
      </div>

      {/* AI Backend Health */}
      <Card className={`border ${
        aiHealth?.status === "ok" ? "border-green-200 bg-green-50/40" :
        aiHealth?.status === "partial" ? "border-yellow-200 bg-yellow-50/40" :
        "border-red-200 bg-red-50/40"
      }`}>
        <CardContent className="py-3 px-4">
          <div className="flex items-center gap-2 flex-wrap">
            {aiHealth?.status === "ok"
              ? <CheckCircle2 className="size-4 text-green-600" />
              : aiHealth?.status === "partial"
              ? <AlertTriangle className="size-4 text-yellow-600" />
              : <XCircle className="size-4 text-red-600" />}
            <span className="text-sm font-semibold">
              AI Backend: {aiHealth?.status === "ok" ? "All models loaded" :
                           aiHealth?.status === "partial" ? "Some models unavailable" :
                           "Backend offline"}
            </span>
            {aiHealth?.models_loaded && (
              <div className="flex flex-wrap gap-1 ml-2">
                {Object.entries(aiHealth.models_loaded).map(([k, v]) => (
                  <span key={k} className={`text-[10px] px-1.5 py-0.5 rounded-full border ${
                    v ? "bg-green-50 text-green-700 border-green-200"
                      : "bg-red-50 text-red-700 border-red-200"
                  }`}>{k.replace(/_/g, " ")}</span>
                ))}
              </div>
            )}
            {aiHealth?.status === "unavailable" && (
              <p className="text-xs text-muted-foreground">
                Start the AI backend: <code className="text-xs bg-muted px-1 rounded">cd ai &amp;&amp; python -m uvicorn api.main:app --host 127.0.0.1 --port 8000</code>
              </p>
            )}
          </div>
        </CardContent>
      </Card>

      {error && (
        <div className="p-3 rounded-lg bg-red-50 border border-red-200 text-sm text-red-700 flex items-center gap-2">
          <Info className="size-4" /> {error}
        </div>
      )}

      {/* Summary stats */}
      {dashboard && (
        <>
          <div className="grid grid-cols-2 md:grid-cols-4 gap-3">
            <StatCard title="KYC Analysed"      value={dashboard.kyc.total}             sub={`${dashboard.kyc.flag} flagged`}    icon={FileSearch}  colour="bg-blue-500" />
            <StatCard title="Fraud Checks"      value={dashboard.fraud.total}            sub={`${dashboard.fraud.unacknowledged} unreviewed`} icon={ShieldAlert} colour="bg-orange-500" />
            <StatCard title="Financial Checks"  value={dashboard.financial.total}        sub={`${dashboard.financial.pressure} under pressure`} icon={IndianRupee} colour="bg-purple-500" />
            <StatCard title="Unack. Alerts"     value={dashboard.fraud.unacknowledged + dashboard.financial.unacknowledged} sub="need admin review" icon={AlertTriangle} colour="bg-red-500" />
          </div>

          {/* KYC breakdown */}
          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <Card>
              <CardHeader className="pb-2">
                <CardTitle className="text-sm flex items-center gap-2">
                  <FileSearch className="size-4 text-blue-500" /> KYC Document Analysis
                </CardTitle>
              </CardHeader>
              <CardContent>
                <PieBar
                  pass={dashboard.kyc.pass}
                  review={dashboard.kyc.review}
                  flag={dashboard.kyc.flag}
                  total={dashboard.kyc.total}
                />
                <div className="mt-3 grid grid-cols-2 gap-1 text-xs">
                  <span className="text-muted-foreground">Blurry: {dashboard.kyc.blurry}</span>
                  <span className="text-muted-foreground">Dark: {dashboard.kyc.dark}</span>
                  <span className="text-muted-foreground">Cropped: {dashboard.kyc.cropped}</span>
                  <span className="text-muted-foreground">Tampered: {dashboard.kyc.tampered}</span>
                  <span className="text-muted-foreground">Duplicates: {dashboard.kyc.duplicates}</span>
                </div>
              </CardContent>
            </Card>

            <Card>
              <CardHeader className="pb-2">
                <CardTitle className="text-sm flex items-center gap-2">
                  <ShieldAlert className="size-4 text-orange-500" /> Fraud Detection
                </CardTitle>
              </CardHeader>
              <CardContent>
                <PieBar
                  pass={dashboard.fraud.normal}
                  review={dashboard.fraud.suspicious}
                  flag={dashboard.fraud.high_priority}
                  total={dashboard.fraud.total}
                />
                <p className="text-xs text-muted-foreground mt-2 italic">
                  Predictions advisory only — no member is automatically penalised.
                </p>
              </CardContent>
            </Card>

            <Card>
              <CardHeader className="pb-2">
                <CardTitle className="text-sm flex items-center gap-2">
                  <IndianRupee className="size-4 text-purple-500" /> Financial Safety
                </CardTitle>
              </CardHeader>
              <CardContent>
                <PieBar
                  pass={dashboard.financial.affordable}
                  review={dashboard.financial.needs_review}
                  flag={dashboard.financial.pressure}
                  total={dashboard.financial.total}
                />
                <p className="text-xs text-muted-foreground mt-2 italic">
                  Self-declared figures. Not verified income data.
                </p>
              </CardContent>
            </Card>
          </div>
        </>
      )}

      {/* Fraud Alerts list */}
      <div>
        <div className="flex items-center justify-between mb-3">
          <h3 className="font-semibold flex items-center gap-2 text-sm">
            <ShieldAlert className="size-4 text-orange-500" />
            Fraud Alerts
            {unackAlerts.length > 0 && (
              <span className="bg-red-500 text-white text-[10px] font-bold px-1.5 py-0.5 rounded-full">
                {unackAlerts.length}
              </span>
            )}
          </h3>
        </div>

        {alerts.length === 0 ? (
          <Card className="border-dashed">
            <CardContent className="py-8 text-center text-sm text-muted-foreground">
              <Shield className="size-10 mx-auto mb-2 text-muted-foreground/40" />
              No fraud alerts recorded yet.
            </CardContent>
          </Card>
        ) : (
          <div className="space-y-2">
            {alerts.slice(0, 20).map(alert => (
              <FraudAlertRow
                key={alert.id}
                alert={alert}
                onAcknowledge={acknowledge}
              />
            ))}
            {alerts.length > 20 && (
              <p className="text-xs text-muted-foreground text-center">
                Showing 20 of {alerts.length} alerts
              </p>
            )}
          </div>
        )}
      </div>

      {/* Footer note */}
      <div className="p-3 rounded-lg bg-muted/50 border text-xs text-muted-foreground">
        <strong>AI System Notes:</strong> All models are trained locally on synthetic data.
        Predictions reflect statistical patterns and do not constitute legal or financial conclusions.
        Human administrator review is required for every flagged case.
        Model files are stored in <code className="bg-muted px-1 rounded">ai/models/</code>.
        No external AI API services are used.
      </div>
    </div>
  );
}
