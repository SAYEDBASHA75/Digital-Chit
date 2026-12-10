import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/bid_item.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class GroupDetailsScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupDetailsScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupDetailsScreen> createState() => _GroupDetailsScreenState();
}

class _GroupDetailsScreenState extends State<GroupDetailsScreen> {
  Map<String, dynamic>? details;
  List<BidItem> bids = [];
  Map<String, dynamic>? winnerAnnouncement;
  String userRole = 'member';
  bool loading = true;
  bool joiningGroup = false;
  Timer? _liveTimer;

  final currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);
  final bidController = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadDetails();
    // Live Auction real-time refresh every 4 seconds
    _liveTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) refreshBidsSilently();
    });
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    bidController.dispose();
    super.dispose();
  }

  Future<void> loadDetails() async {
    setState(() => loading = true);
    final results = await Future.wait([
      ApiService.fetchGroupDetails(widget.groupId),
      ApiService.fetchUserRole(),
      ApiService.fetchGroupWinner(widget.groupId),
    ]);

    if (mounted) {
      final groupData = results[0] as Map<String, dynamic>;
      final role = results[1] as String;
      final winner = results[2] as Map<String, dynamic>?;

      // Extract member names for bid cross-referencing
      final membersList = groupData['members'] as List? ?? [];
      final Map<String, String> memberNames = {};
      for (final m in membersList) {
        if (m is Map) {
          final id = m['id']?.toString() ?? m['userId']?.toString() ?? '';
          final name = m['name']?.toString() ?? m['email']?.toString() ?? 'Member';
          if (id.isNotEmpty) memberNames[id] = name;
        }
      }

      final bidsList = await ApiService.fetchGroupBids(widget.groupId, memberNames: memberNames);

      setState(() {
        details = groupData;
        userRole = role;
        winnerAnnouncement = winner;
        bids = bidsList;
        loading = false;
      });
    }
  }

  Future<void> refreshBidsSilently() async {
    final membersList = details?['members'] as List? ?? [];
    final Map<String, String> memberNames = {};
    for (final m in membersList) {
      if (m is Map) {
        final id = m['id']?.toString() ?? m['userId']?.toString() ?? '';
        final name = m['name']?.toString() ?? m['email']?.toString() ?? 'Member';
        if (id.isNotEmpty) memberNames[id] = name;
      }
    }
    final updatedBids = await ApiService.fetchGroupBids(widget.groupId, memberNames: memberNames);
    final winner = await ApiService.fetchGroupWinner(widget.groupId);
    if (mounted) {
      setState(() {
        bids = updatedBids;
        winnerAnnouncement = winner;
      });
    }
  }

  void showPlaceBidDialog(num totalAmount) {
    bidController.clear();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Row(
          children: [
            Text('🔨 ', style: TextStyle(fontSize: 20)),
            Text('Place Live Auction Bid', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter the discount / forfeit amount you offer from the prize pool. The highest discount (lowest payout) wins the prize money:',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: bidController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Discount Bid Amount (₹) *',
                hintText: 'e.g. 8000',
                prefixIcon: Icon(Icons.currency_rupee, color: AppTheme.primaryLight),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Max allowed bid: ${currencyFormat.format(totalAmount)}',
              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
            onPressed: () async {
              final discount = int.tryParse(bidController.text.trim()) ?? 0;
              if (discount <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    backgroundColor: Colors.redAccent,
                    content: Text('Please enter a valid bid discount amount.'),
                  ),
                );
                return;
              }
              Navigator.pop(ctx);
              final group = details?['group'] as Map<String, dynamic>?;
              final month = (group?['currentMonth'] ?? group?['current_month'] ?? 1) as int;

              final ok = await ApiService.placeBid(
                groupId: widget.groupId,
                groupName: widget.groupName,
                discountAmount: discount,
                month: month,
              );

              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: ok ? AppTheme.accentGreen : Colors.redAccent,
                    content: Text(ok
                        ? '✅ Live bid of ${currencyFormat.format(discount)} submitted successfully!'
                        : 'Failed to place bid. Please try again.'),
                  ),
                );
                refreshBidsSilently();
              }
            },
            child: const Text('Confirm Bid'),
          ),
        ],
      ),
    );
  }

  Future<void> resolveAuction() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('Resolve Auction & Announce Winner?'),
        content: const Text(
          'This will close the current bidding round, select the winning lowest bid, calculate member dividends, and broadcast the winner.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentGreen),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm Resolve'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => loading = true);
    final res = await ApiService.resolveAuction(widget.groupId);
    if (mounted) {
      setState(() => loading = false);
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppTheme.accentGreen,
            content: Text('🎉 Auction resolved and winner announced!'),
          ),
        );
        loadDetails();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text(res['error'] ?? 'Auction resolution failed.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final group = details?['group'] as Map<String, dynamic>?;
    final members = details?['members'] as List? ?? [];

    final totalAmount = (group?['totalAmount'] ?? group?['total_amount'] ?? 100000) as num;
    final monthly = (group?['monthlyContribution'] ?? group?['monthly_contribution'] ?? 5000) as num;
    final duration = (group?['duration'] ?? 20) as num;
    final currentMonth = (group?['currentMonth'] ?? group?['current_month'] ?? 1) as num;
    final upi = group?['organizerUpiId']?.toString() ?? 'organizer@upi';
    final nextBidDate = group?['nextBidDate']?.toString() ?? 'TBD';

    // 6-character Join Code
    final rawId = widget.groupId.replaceAll('-', '');
    final joinCode = group?['inviteCode']?.toString() ??
        group?['code']?.toString() ??
        (rawId.length >= 6 ? rawId.substring(0, 6).toUpperCase() : rawId.toUpperCase());

    final isAdmin = userRole == 'admin';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(widget.groupName),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Bids',
            onPressed: loadDetails,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryLight))
          : RefreshIndicator(
              color: AppTheme.primaryLight,
              onRefresh: loadDetails,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // ─────────────────────────────────────────────
                  // Group Header Card with Join Code
                  // ─────────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2E1065), Color(0xFF1E1B4B)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                widget.groupName,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.accentGreen.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppTheme.accentGreen.withOpacity(0.5)),
                              ),
                              child: const Text(
                                'ACTIVE POOL',
                                style: TextStyle(color: AppTheme.accentGreen, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Join Code Box
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.accentCyan.withOpacity(0.4)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.key, color: AppTheme.accentCyan, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                'Group Join Code: $joinCode',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.accentCyan,
                                  fontSize: 14,
                                  letterSpacing: 1.5,
                                ),
                              ),
                              const Spacer(),
                              InkWell(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: joinCode));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      backgroundColor: AppTheme.accentGreen,
                                      content: Text('Join code copied!'),
                                    ),
                                  );
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(Icons.copy, color: AppTheme.accentCyan, size: 18),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Key Metrics
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _infoBlock('Total Pool', currencyFormat.format(totalAmount)),
                            _infoBlock('Monthly EMI', currencyFormat.format(monthly)),
                            _infoBlock('Duration', '$duration Mos'),
                            _infoBlock('Members', '${members.length} Joined'),
                          ],
                        ),
                        const SizedBox(height: 14),

                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (currentMonth / duration).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: AppTheme.surface,
                            valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.primary),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Cycle: Month $currentMonth of $duration',
                              style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                            ),
                            Text(
                              'Next Auction: $nextBidDate',
                              style: const TextStyle(fontSize: 11, color: AppTheme.accentCyan),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ─────────────────────────────────────────────
                  // WINNER ANNOUNCEMENT (if available)
                  // ─────────────────────────────────────────────
                  if (winnerAnnouncement != null) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF064E3B), Color(0xFF0F172A)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.accentGreen),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Text('🏆 ', style: TextStyle(fontSize: 22)),
                              Text(
                                'Month Winner Declared!',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _infoBlock(
                                  'Winner Name',
                                  winnerAnnouncement!['winnerName']?.toString() ?? 'Member',
                                ),
                              ),
                              Expanded(
                                child: _infoBlock(
                                  'Winning Bid Discount',
                                  currencyFormat.format(winnerAnnouncement!['winningBid'] ?? 0),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _infoBlock(
                                  'Net Prize Payout',
                                  currencyFormat.format(winnerAnnouncement!['prizePayout'] ?? (totalAmount - (winnerAnnouncement!['winningBid'] ?? 0))),
                                ),
                              ),
                              Expanded(
                                child: _infoBlock(
                                  'Dividend / Member',
                                  currencyFormat.format(winnerAnnouncement!['dividendPerMember'] ?? 0),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // ─────────────────────────────────────────────
                  // LIVE AUCTION BIDDING CARD
                  // ─────────────────────────────────────────────
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Text('🔨', style: TextStyle(fontSize: 20)),
                                  SizedBox(width: 8),
                                  Text(
                                    'Live Auction Bidding',
                                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.circle, color: Colors.redAccent, size: 8),
                                    SizedBox(width: 5),
                                    Text('LIVE', style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Reverse bidding auction for this cycle. The member who offers the highest discount wins the prize pool.',
                            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                          ),
                          const SizedBox(height: 14),

                          // Bidding Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primary,
                                    minimumSize: const Size.fromHeight(44),
                                  ),
                                  icon: const Icon(Icons.gavel, size: 18),
                                  label: const Text('Place Live Bid'),
                                  onPressed: () => showPlaceBidDialog(totalAmount),
                                ),
                              ),
                              if (isAdmin) ...[
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.accentGreen,
                                    minimumSize: const Size(120, 44),
                                  ),
                                  icon: const Icon(Icons.check_circle_outline, size: 18),
                                  label: const Text('Resolve'),
                                  onPressed: resolveAuction,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Live Bid History Feed ("who bid and what amount bid")
                          const Text(
                            'Current Round Bids (Who Bid & Amount):',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                          ),
                          const SizedBox(height: 10),

                          if (bids.isEmpty)
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Center(
                                child: Text(
                                  'No bids placed yet for this round. Be the first to place a bid!',
                                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                                ),
                              ),
                            )
                          else ...[
                            ...bids.map((b) {
                              final isWon = b.status == 'won';
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isWon ? AppTheme.accentGreen.withOpacity(0.15) : AppTheme.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isWon ? AppTheme.accentGreen : AppTheme.border,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: AppTheme.primary.withOpacity(0.25),
                                      child: Text(
                                        b.userName.isNotEmpty ? b.userName[0].toUpperCase() : 'B',
                                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryLight),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            b.userName,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                                          ),
                                          Text(
                                            'Month ${b.month} • ${b.bidDate.contains("T") ? b.bidDate.split("T").first : b.bidDate}',
                                            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          currencyFormat.format(b.bidAmount),
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: isWon ? AppTheme.accentGreen : AppTheme.accentCyan,
                                          ),
                                        ),
                                        Text(
                                          isWon ? 'WINNER' : 'BID DISCOUNT',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: isWon ? AppTheme.accentGreen : AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ─────────────────────────────────────────────
                  // ALL SUBSCRIBED MEMBERS DETAILS
                  // ─────────────────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Subscribed Members (${members.length})',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                      Text(
                        'Organizer: $upi',
                        style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (members.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.cardBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Center(
                        child: Text(
                          'No members joined this group yet. Share the code to invite.',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                        ),
                      ),
                    )
                  else
                    ...members.map((m) {
                      final name = m['name']?.toString() ?? 'Member';
                      final email = m['email']?.toString() ?? '';
                      final phone = m['phone']?.toString() ?? '';
                      final role = m['role']?.toString() ?? 'member';
                      final isAdm = role.toLowerCase() == 'admin';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.cardBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: isAdm
                                  ? AppTheme.primary.withOpacity(0.3)
                                  : AppTheme.accentCyan.withOpacity(0.2),
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : 'M',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isAdm ? AppTheme.primaryLight : AppTheme.accentCyan,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        name,
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textPrimary, fontSize: 14),
                                      ),
                                      if (isAdm) ...[
                                        const SizedBox(width: 4),
                                        const Text('👑', style: TextStyle(fontSize: 12)),
                                      ],
                                    ],
                                  ),
                                  if (email.isNotEmpty)
                                    Text(
                                      email,
                                      style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                    ),
                                  if (phone.isNotEmpty)
                                    Text(
                                      phone,
                                      style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                                    ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isAdm ? AppTheme.primary.withOpacity(0.2) : AppTheme.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: isAdm ? AppTheme.primaryLight : AppTheme.border),
                              ),
                              child: Text(
                                role.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isAdm ? AppTheme.primaryLight : AppTheme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _infoBlock(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        const SizedBox(height: 3),
        Text(val, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
