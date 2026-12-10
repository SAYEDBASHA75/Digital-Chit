import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/chit_group.dart';
import '../models/transaction_item.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class PaymentsScreen extends StatefulWidget {
  final ChitGroup? preselectedGroup;
  const PaymentsScreen({super.key, this.preselectedGroup});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  List<TransactionItem> transactions = [];
  bool loading = true;
  final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    setState(() => loading = true);
    final data = await ApiService.fetchTransactions();
    if (mounted) {
      setState(() {
        transactions = data;
        loading = false;
      });
    }
  }

  Future<void> launchUPI(String upiId, int amount, String name,
      {String? groupId}) async {
    final upiUrl =
        'upi://pay?pa=$upiId&pn=${Uri.encodeComponent(name)}&am=$amount&cu=INR';
    final uri = Uri.parse(upiUrl);

    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (launched) {
        // ✅ Automatically store the payment attempt via Edge Function → payments table
        await ApiService.recordPayment(
          groupId: groupId ?? name,
          groupName: name,
          amount: amount,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: Color(0xFF059669),
              content: Text(
                '✅ Payment initiated & recorded! Admin will verify your UTR.',
              ),
            ),
          );
          // Refresh transaction list to show new entry
          await loadTransactions();
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'No UPI application found. Please install PhonePe, GPay, or Paytm.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open UPI app: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.preselectedGroup;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: RefreshIndicator(
        color: AppTheme.primaryLight,
        backgroundColor: AppTheme.surface,
        onRefresh: loadTransactions,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Pay Now Banner if group provided
            if (group != null) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3B0764), Color(0xFF1E1B4B)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.primaryLight.withOpacity(0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Text('💳', style: TextStyle(fontSize: 20)),
                        SizedBox(width: 8),
                        Text(
                          'Pending Installment Payment',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Group: ${group.name}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Due Amount: ${currencyFormat.format(group.monthlyContribution)}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.accentCyan),
                    ),
                    const SizedBox(height: 14),

                    if (group.organizerUpiId != null && group.organizerUpiId!.isNotEmpty)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          minimumSize: const Size.fromHeight(46),
                        ),
                        icon: const Icon(Icons.flash_on, color: Colors.amber),
                        label: Text('Pay Now with UPI (${group.organizerUpiId})'),
                        onPressed: () => launchUPI(
                          group.organizerUpiId!,
                          group.monthlyContribution,
                          group.organizerName ?? group.name,
                          groupId: group.id,
                        ),
                      )
                    else
                      const Text(
                        'Note: Organizer UPI ID is not configured for this pool. Contact the admin for payment details.',
                        style: TextStyle(color: AppTheme.accentAmber, fontSize: 12),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            const Text(
              'Payment History',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 4),
            const Text(
              'All recorded chit installment payments & payouts',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),

            if (loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: AppTheme.primaryLight),
                ),
              )
            else if (transactions.isEmpty)
              Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppTheme.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: const Column(
                  children: [
                    Text('💳', style: TextStyle(fontSize: 40)),
                    SizedBox(height: 12),
                    Text(
                      'No Transactions Yet',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Your payment receipts will appear here after you pay installments.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              )
            else
              ...transactions.map((tx) {
                final isSuccess = tx.status.toLowerCase() == 'completed' || tx.status.toLowerCase() == 'verified';

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (isSuccess ? AppTheme.accentGreen : AppTheme.accentAmber).withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isSuccess ? Icons.check_circle_outline : Icons.schedule,
                          color: isSuccess ? AppTheme.accentGreen : AppTheme.accentAmber,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tx.groupName,
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary, fontSize: 14),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              tx.date,
                              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                            ),
                            if (tx.utr != null && tx.utr!.isNotEmpty)
                              Text(
                                'Ref: ${tx.utr}',
                                style: const TextStyle(color: AppTheme.primaryLight, fontSize: 10),
                              ),
                          ],
                        ),
                      ),
                      Text(
                        currencyFormat.format(tx.amount),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isSuccess ? AppTheme.accentGreen : AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
