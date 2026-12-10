import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class CreateGroupScreen extends StatefulWidget {
  final VoidCallback? onGroupCreated;
  const CreateGroupScreen({super.key, this.onGroupCreated});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final nameController = TextEditingController();
  final totalAmountController = TextEditingController();
  final monthlyContributionController = TextEditingController();
  final durationController = TextEditingController();
  final upiIdController = TextEditingController();
  final nextBidDateController = TextEditingController();
  bool loading = false;

  Future<void> submitCreateGroup() async {
    final name = nameController.text.trim();
    final total = int.tryParse(totalAmountController.text.trim()) ?? 0;
    final monthly = int.tryParse(monthlyContributionController.text.trim()) ?? 0;
    final duration = int.tryParse(durationController.text.trim()) ?? 0;
    final upi = upiIdController.text.trim();
    final bidDate = nextBidDateController.text.trim();

    if (name.isEmpty || total <= 0 || monthly <= 0 || duration <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.redAccent,
          content: Text('Please fill all required group details with valid values.'),
        ),
      );
      return;
    }

    final totalMembers = (total ~/ monthly) < 2 ? 2 : (total ~/ monthly);

    setState(() => loading = true);

    final res = await ApiService.createGroupWithCode(
      name: name,
      totalAmount: total,
      monthlyContribution: monthly,
      duration: duration,
      totalMembers: totalMembers,
      nextBidDate: bidDate.isNotEmpty ? bidDate : null,
      organizerUpiId: upi.isNotEmpty ? upi : null,
    );

    if (mounted) {
      setState(() => loading = false);
      if (res['success'] == true) {
        final code = res['inviteCode']?.toString() ?? 'JOIN-CODE';
        nameController.clear();
        totalAmountController.clear();
        monthlyContributionController.clear();
        durationController.clear();
        upiIdController.clear();
        nextBidDateController.clear();

        // Show generated group code modal
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surface,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Text('🎉 ', style: TextStyle(fontSize: 24)),
                Expanded(
                  child: Text(
                    'Group Created Successfully!',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chit fund "$name" is active. Share this 6-character code with members to let them join:',
                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.accentGreen.withOpacity(0.6), width: 1.5),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'GROUP JOIN CODE',
                        style: TextStyle(fontSize: 10, letterSpacing: 1.5, color: AppTheme.textSecondary, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        code,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                          color: AppTheme.accentGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Copy Join Code'),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: AppTheme.accentGreen,
                          content: Text('Join code copied to clipboard!'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  widget.onGroupCreated?.call();
                },
                child: const Text('Go to Dashboard', style: TextStyle(color: AppTheme.primaryLight)),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text(res['error'] ?? 'Failed to create group.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Create Chit Group',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 4),
            const Text(
              'Set up a new chit fund pool; a unique 6-character code will be generated for members to join',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 20),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Group Name *',
                        hintText: 'e.g. Diwan Diamond Chit 2026',
                        prefixIcon: Icon(Icons.group_work_outlined, color: AppTheme.primaryLight),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: totalAmountController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Total Pool (₹) *',
                              hintText: '100000',
                              prefixIcon: Icon(Icons.currency_rupee, color: AppTheme.primaryLight),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: monthlyContributionController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Monthly (₹) *',
                              hintText: '5000',
                              prefixIcon: Icon(Icons.calendar_month, color: AppTheme.primaryLight),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: durationController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Duration (Months) *',
                              hintText: '20',
                              prefixIcon: Icon(Icons.timer_outlined, color: AppTheme.primaryLight),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: nextBidDateController,
                            decoration: const InputDecoration(
                              labelText: 'Next Bid Date',
                              hintText: '2026-11-01',
                              prefixIcon: Icon(Icons.event_outlined, color: AppTheme.primaryLight),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    TextField(
                      controller: upiIdController,
                      decoration: const InputDecoration(
                        labelText: 'Organizer UPI ID (Optional)',
                        hintText: 'organizer@okhdfcbank',
                        prefixIcon: Icon(Icons.qr_code_2, color: AppTheme.primaryLight),
                      ),
                    ),
                    const SizedBox(height: 24),

                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: loading ? null : submitCreateGroup,
                      icon: loading
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.add_task),
                      label: Text(
                        loading ? 'Generating Group Code...' : 'Create Group & Generate Code',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
