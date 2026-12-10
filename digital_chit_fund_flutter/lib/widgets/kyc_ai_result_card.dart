import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Displays the result of a full KYC AI analysis.
/// [result] must be the response from AiService.fullKycAnalysis(),
/// with top-level keys: quality, tampering, duplicate, ocr, overall.
class KycAiResultCard extends StatefulWidget {
  final Map<String, dynamic> result;
  final bool showDetails;

  const KycAiResultCard({
    super.key,
    required this.result,
    this.showDetails = false,
  });

  @override
  State<KycAiResultCard> createState() => _KycAiResultCardState();
}

class _KycAiResultCardState extends State<KycAiResultCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.showDetails;
  }

  @override
  Widget build(BuildContext context) {
    final overall = widget.result['overall'] as Map<String, dynamic>? ?? {};
    final status = overall['status'] as String? ?? 'review';

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _statusBorderColor(status).withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBanner(overall, status),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: _buildPillRow(),
          ),
          _buildExpandToggle(),
          if (_expanded) _buildExpandedSection(),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Overall status banner
  // ─────────────────────────────────────────────

  Widget _buildBanner(Map<String, dynamic> overall, String status) {
    final message = overall['message'] as String? ?? _defaultMessage(status);
    final color = _statusColor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Row(
        children: [
          Icon(_statusIcon(status), color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _statusLabel(status),
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                if (message.isNotEmpty)
                  Text(message, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // 4 pills: Quality | Tampering | Duplicate | OCR
  // ─────────────────────────────────────────────

  Widget _buildPillRow() {
    final quality = widget.result['quality'] as Map<String, dynamic>? ?? {};
    final tampering = widget.result['tampering'] as Map<String, dynamic>? ?? {};
    final duplicate = widget.result['duplicate'] as Map<String, dynamic>? ?? {};
    final ocr = widget.result['ocr'] as Map<String, dynamic>? ?? {};

    final qualityLabel = quality['label'] as String? ?? 'unknown';
    final tamperingLabel = tampering['label'] as String? ?? 'unknown';
    final dupStatus = duplicate['is_duplicate'] == true ? 'duplicate' : 'unique';
    final ocrStatus = (ocr['fields_found'] as num?)?.toInt() != null ? 'parsed' : 'pending';

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        _Pill(label: 'Quality: $qualityLabel', color: _qualityColor(qualityLabel)),
        _Pill(label: 'Tampering: $tamperingLabel', color: _tamperingColor(tamperingLabel)),
        _Pill(label: dupStatus, color: dupStatus == 'duplicate' ? Colors.redAccent : AppTheme.accentGreen),
        _Pill(label: 'OCR: $ocrStatus', color: ocrStatus == 'parsed' ? AppTheme.accentCyan : AppTheme.textSecondary),
      ],
    );
  }

  // ─────────────────────────────────────────────
  // Expand/collapse toggle
  // ─────────────────────────────────────────────

  Widget _buildExpandToggle() {
    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Text(
              _expanded ? 'Hide details' : 'Show details',
              style: const TextStyle(color: AppTheme.primaryLight, fontSize: 12),
            ),
            const SizedBox(width: 4),
            Icon(
              _expanded ? Icons.expand_less : Icons.expand_more,
              color: AppTheme.primaryLight,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Expanded detail section
  // ─────────────────────────────────────────────

  Widget _buildExpandedSection() {
    final quality = widget.result['quality'] as Map<String, dynamic>? ?? {};
    final tampering = widget.result['tampering'] as Map<String, dynamic>? ?? {};
    final ocr = widget.result['ocr'] as Map<String, dynamic>? ?? {};
    final disclaimer = widget.result['disclaimer'] as String? ??
        'AI analysis is advisory only. Trained on synthetic data.';

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(color: AppTheme.border, height: 20),

          // Quality probabilities
          if ((quality['probabilities'] as Map?)?.isNotEmpty == true) ...[
            const Text('Quality probabilities', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: (quality['probabilities'] as Map<String, dynamic>).entries.map((e) {
                final pct = ((e.value as num?) ?? 0) * 100;
                return Chip(
                  label: Text('${e.key}: ${pct.toStringAsFixed(0)}%',
                      style: const TextStyle(fontSize: 10, color: AppTheme.textPrimary)),
                  backgroundColor: AppTheme.surface,
                  side: const BorderSide(color: AppTheme.border),
                  padding: EdgeInsets.zero,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
          ],

          // Tampering anomaly score
          if (tampering['anomaly_score'] != null) ...[
            Row(
              children: [
                const Text('Tampering anomaly score: ', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                Text(
                  '${((tampering['anomaly_score'] as num).toDouble() * 100).toStringAsFixed(1)}%',
                  style: const TextStyle(color: AppTheme.accentAmber, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],

          // OCR field checks
          if ((ocr['fields'] as Map?)?.isNotEmpty == true) ...[
            const Text('OCR field checks', style: TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
            const SizedBox(height: 6),
            ...(ocr['fields'] as Map<String, dynamic>).entries.map((e) {
              final present = e.value == true || (e.value is String && (e.value as String).isNotEmpty);
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      present ? Icons.check_circle_outline : Icons.cancel_outlined,
                      size: 14,
                      color: present ? AppTheme.accentGreen : Colors.redAccent,
                    ),
                    const SizedBox(width: 6),
                    Text(e.key, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                    if (e.value is String && (e.value as String).isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          e.value as String,
                          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
            const SizedBox(height: 10),
          ],

          // Disclaimer
          Text(
            disclaimer,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 10,
              fontStyle: FontStyle.italic,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────
  // Color/label helpers
  // ─────────────────────────────────────────────

  Color _statusColor(String status) {
    switch (status) {
      case 'pass':
        return AppTheme.accentGreen;
      case 'flag':
        return Colors.redAccent;
      default:
        return AppTheme.accentAmber;
    }
  }

  Color _statusBorderColor(String status) => _statusColor(status);

  IconData _statusIcon(String status) {
    switch (status) {
      case 'pass':
        return Icons.check_circle_outline;
      case 'flag':
        return Icons.flag_outlined;
      default:
        return Icons.info_outline;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'pass':
        return 'KYC Passed';
      case 'flag':
        return 'KYC Flagged – Human Review Required';
      default:
        return 'KYC Needs Review';
    }
  }

  String _defaultMessage(String status) {
    switch (status) {
      case 'pass':
        return 'Document appears genuine and clear.';
      case 'flag':
        return 'One or more checks raised concerns.';
      default:
        return 'Manual review recommended.';
    }
  }

  Color _qualityColor(String label) {
    switch (label) {
      case 'clear':
        return AppTheme.accentGreen;
      case 'blurry':
      case 'dark':
      case 'cropped':
        return AppTheme.accentAmber;
      default:
        return AppTheme.textSecondary;
    }
  }

  Color _tamperingColor(String label) {
    switch (label) {
      case 'genuine':
        return AppTheme.accentGreen;
      case 'suspicious':
        return Colors.redAccent;
      default:
        return AppTheme.textSecondary;
    }
  }
}

// ─────────────────────────────────────────────
// Small colored pill chip
// ─────────────────────────────────────────────

class _Pill extends StatelessWidget {
  final String label;
  final Color color;

  const _Pill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600),
      ),
    );
  }
}
