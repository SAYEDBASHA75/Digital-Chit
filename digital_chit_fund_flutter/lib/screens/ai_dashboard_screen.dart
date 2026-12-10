import 'package:flutter/material.dart';
import '../services/ai_service.dart';
import '../theme/app_theme.dart';

class AIDashboardScreen extends StatefulWidget {
  const AIDashboardScreen({super.key});

  @override
  State<AIDashboardScreen> createState() => _AIDashboardScreenState();
}

class _AIDashboardScreenState extends State<AIDashboardScreen> {
  Map<String, dynamic>? _dashboard;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final data = await AiService.fetchDashboard();
    if (!mounted) return;
    if (data.containsKey('error')) {
      setState(() {
        _loading = false;
        _error = data['error'] as String?;
      });
    } else {
      setState(() {
        _loading = false;
        _dashboard = data;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('AI Monitoring Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primary))
          : RefreshIndicator(
              color: AppTheme.primary,
              backgroundColor: AppTheme.surface,
              onRefresh: _load,
              child: _error != null
                  ? _buildUnavailable()
                  : _buildContent(),
            ),
    );
  }

  // ─────────────────────────────────────────────
  // Unavailable state
  // ─────────────────────────────────────────────

  Widget _buildUnavailable() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.cloud_off, color: Colors.redAccent, size: 22),
                  SizedBox(width: 10),
                  Text(
                    'AI Backend Unavailable',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'The AI backend is not reachable. Start it locally with:',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.border),
                ),
                child: const SelectableText(
                  'cd ai && python -m uvicorn api.main:app --host 127.0.0.1 --port 8000',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: AppTheme.accentCyan,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _error ?? '',
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Main dashboard content
  // ─────────────────────────────────────────────

  Widget _buildContent() {
    final d = _dashboard!;
    final status = d['status'] as Map<String, dynamic>? ?? {};
    final kyc = d['kyc'] as Map<String, dynamic>? ?? {};
    final fraud = d['fraud'] as Map<String, dynamic>? ?? {};
    final financial = d['financial'] as Map<String, dynamic>? ?? {};

    final int kycTotal = (kyc['total'] as num?)?.toInt() ?? 0;
    final int fraudTotal = (fraud['total'] as num?)?.toInt() ?? 0;
    final int financialTotal = (financial['total'] as num?)?.toInt() ?? 0;
    final int fraudUnack = (fraud['unacknowledged'] as num?)?.toInt() ?? 0;
    final int financialUnack = (financial['unacknowledged'] as num?)?.toInt() ?? 0;
    final int unreviewedAlerts = fraudUnack + financialUnack;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildStatusCard(status),
        const SizedBox(height: 16),
        _buildStatGrid(kycTotal, fraudTotal, financialTotal, unreviewedAlerts),
        const SizedBox(height: 20),
        _buildBreakdownSection(
          title: 'KYC Analysis',
          icon: Icons.verified_user_outlined,
          bars: [
            _BarData('Pass', kyc['pass'], kycTotal, AppTheme.accentGreen),
            _BarData('Review', kyc['review'], kycTotal, AppTheme.accentAmber),
            _BarData('Flagged', kyc['flagged'], kycTotal, Colors.redAccent),
          ],
        ),
        const SizedBox(height: 16),
        _buildBreakdownSection(
          title: 'Fraud Detection',
          icon: Icons.shield_outlined,
          bars: [
            _BarData('Normal', fraud['normal'], fraudTotal, AppTheme.accentGreen),
            _BarData('Suspicious', fraud['suspicious'], fraudTotal, AppTheme.accentAmber),
            _BarData('High Priority', fraud['high_priority'], fraudTotal, Colors.redAccent),
          ],
        ),
        const SizedBox(height: 16),
        _buildBreakdownSection(
          title: 'Financial Safety',
          icon: Icons.account_balance_wallet_outlined,
          bars: [
            _BarData('Affordable', financial['affordable'], financialTotal, AppTheme.accentGreen),
            _BarData('Needs Review', financial['needs_review'], financialTotal, AppTheme.accentAmber),
            _BarData('Under Pressure', financial['pressure'], financialTotal, Colors.redAccent),
          ],
        ),
        const SizedBox(height: 16),
        _buildDisclaimer(),
        const SizedBox(height: 20),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Status card
  // ─────────────────────────────────────────────

  Widget _buildStatusCard(Map<String, dynamic> status) {
    final backendStatus = status['status'] as String? ?? 'unknown';
    final models = status['models'] as Map<String, dynamic>? ?? {};

    Color headerColor;
    IconData headerIcon;
    String headerText;

    if (backendStatus == 'ok') {
      headerColor = AppTheme.accentGreen;
      headerIcon = Icons.check_circle_outline;
      headerText = 'AI Backend Online';
    } else if (backendStatus == 'partial') {
      headerColor = AppTheme.accentAmber;
      headerIcon = Icons.warning_amber_outlined;
      headerText = 'AI Backend Partial';
    } else {
      headerColor = Colors.redAccent;
      headerIcon = Icons.error_outline;
      headerText = 'AI Backend Offline';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: headerColor.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(headerIcon, color: headerColor, size: 20),
              const SizedBox(width: 8),
              Text(
                headerText,
                style: TextStyle(
                  color: headerColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ],
          ),
          if (models.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: models.entries.map((e) {
                final isOk = e.value == true || e.value == 'ok';
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: isOk ? AppTheme.accentGreen : Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      e.key,
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // 2×2 stat grid
  // ─────────────────────────────────────────────

  Widget _buildStatGrid(int kycTotal, int fraudTotal, int financialTotal, int alerts) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _StatCard(label: 'KYC Analysed', value: kycTotal, icon: Icons.verified_user_outlined, color: AppTheme.accentCyan),
        _StatCard(label: 'Fraud Checks', value: fraudTotal, icon: Icons.shield_outlined, color: AppTheme.primary),
        _StatCard(label: 'Financial Checks', value: financialTotal, icon: Icons.account_balance_wallet_outlined, color: AppTheme.accentGreen),
        _StatCard(
          label: 'Unreviewed Alerts',
          value: alerts,
          icon: Icons.notifications_active_outlined,
          color: alerts > 0 ? Colors.redAccent : AppTheme.textSecondary,
          highlight: alerts > 0,
        ),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Breakdown section with progress bars
  // ─────────────────────────────────────────────

  Widget _buildBreakdownSection({
    required String title,
    required IconData icon,
    required List<_BarData> bars,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppTheme.primaryLight, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...bars.map((b) => _buildProgressBar(b)),
        ],
      ),
    );
  }

  Widget _buildProgressBar(_BarData bar) {
    final total = bar.total ?? 0;
    final count = (bar.count as num?)?.toInt() ?? 0;
    final pct = total > 0 ? count / total : 0.0;
    final pctText = total > 0 ? '${(pct * 100).toStringAsFixed(1)}%' : '0%';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(bar.label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              Text('$count  $pctText', style: TextStyle(color: bar.color, fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: AppTheme.border,
              valueColor: AlwaysStoppedAnimation<Color>(bar.color),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Disclaimer
  // ─────────────────────────────────────────────

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.border),
      ),
      child: const Text(
        '⚠️  All AI outputs are advisory only. Models were trained on synthetic data and '
        'may not reflect real-world conditions. Human review is required before taking any '
        'action on AI recommendations. AI flags never automatically block or penalise users.',
        style: TextStyle(
          color: AppTheme.textSecondary,
          fontSize: 11,
          fontStyle: FontStyle.italic,
          height: 1.6,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────

class _BarData {
  final String label;
  final dynamic count;
  final int? total;
  final Color color;

  const _BarData(this.label, this.count, this.total, this.color);
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final bool highlight;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlight ? color.withOpacity(0.5) : AppTheme.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 20),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$value',
                style: TextStyle(
                  color: color,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
