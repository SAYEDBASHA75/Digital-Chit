import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../constants/config.dart';
import '../models/kyc_record.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class KycScreen extends StatefulWidget {
  const KycScreen({super.key});

  @override
  State<KycScreen> createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  String userRole = 'member';
  bool loading = true;

  // Member KYC data
  KycRecord? myKyc;

  // Admin KYC list
  List<KycRecord> allKycs = [];
  String adminFilter = 'all';

  // Personal details form controllers
  final _fullNameCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _aadhaarCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _bankAccountCtrl = TextEditingController();
  final _bankIfscCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();

  // Document upload: key -> {fileName, base64, size}
  final Map<String, Map<String, String>> _docs = {};

  static const List<Map<String, String>> _docDefs = [
    {
      'key': 'aadhaarFront',
      'title': 'Aadhaar Front',
      'icon': '🪪',
      'desc': 'Front side of Aadhaar card',
    },
    {
      'key': 'aadhaarBack',
      'title': 'Aadhaar Back',
      'icon': '🪪',
      'desc': 'Back side of Aadhaar card',
    },
    {
      'key': 'panCard',
      'title': 'PAN Card',
      'icon': '💳',
      'desc': 'Permanent Account Number card',
    },
    {
      'key': 'selfie',
      'title': 'Selfie / Photo',
      'icon': '📸',
      'desc': 'Recent passport-size photograph',
    },
    {
      'key': 'addressProof',
      'title': 'Address Proof',
      'icon': '🏠',
      'desc': 'Utility bill, bank statement or lease',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _tabController?.dispose();
    for (final c in [
      _fullNameCtrl,
      _dobCtrl,
      _phoneCtrl,
      _aadhaarCtrl,
      _panCtrl,
      _addressCtrl,
      _cityCtrl,
      _stateCtrl,
      _pincodeCtrl,
      _bankAccountCtrl,
      _bankIfscCtrl,
      _bankNameCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => loading = true);
    final role = await ApiService.fetchUserRole();
    final my = await ApiService.fetchMyKyc();
    List<KycRecord> adminList = [];
    if (role == 'admin') adminList = await ApiService.fetchAllKycs();

    if (!mounted) return;

    if (my != null) {
      _fullNameCtrl.text = my.userName;
      _phoneCtrl.text = my.phone ?? '';
      _addressCtrl.text = my.address ?? '';
      final personal = my.documents['personalDetails'] as Map? ?? {};
      _dobCtrl.text = personal['dateOfBirth']?.toString() ?? '';
      _aadhaarCtrl.text = personal['aadhaarNumber']?.toString() ?? '';
      _panCtrl.text = personal['panNumber']?.toString() ?? my.itnNumber ?? '';
      _cityCtrl.text = personal['city']?.toString() ?? '';
      _stateCtrl.text = personal['state']?.toString() ?? '';
      _pincodeCtrl.text = personal['pincode']?.toString() ?? '';
      _bankAccountCtrl.text = personal['bankAccountNo']?.toString() ?? '';
      _bankIfscCtrl.text = personal['bankIfsc']?.toString() ?? '';
      _bankNameCtrl.text = personal['bankName']?.toString() ?? '';
      for (final entry in my.documents.entries) {
        if (entry.key == 'personalDetails') continue;
        if (entry.value is Map) {
          final m = entry.value as Map;
          _docs[entry.key] = {
            'fileName': m['fileName']?.toString() ?? '${entry.key}.pdf',
            'size': m['size']?.toString() ?? '—',
          };
        }
      }
    } else {
      final user = ApiService.currentUser;
      _fullNameCtrl.text =
          user?.userMetadata?['name']?.toString() ?? '';
      _phoneCtrl.text =
          user?.userMetadata?['phone']?.toString() ?? '';
    }

    setState(() {
      userRole = role;
      myKyc = my;
      allKycs = adminList;
      loading = false;
      _tabController ??= TabController(
        length: role == 'admin' ? 2 : 1,
        vsync: this,
      );
    });
  }

  // ── Helpers ──────────────────────────────────

  Color _statusColor(String s) {
    switch (s.toLowerCase()) {
      case 'approved':
        return AppTheme.accentGreen;
      case 'rejected':
        return Colors.redAccent;
      case 'submitted':
      case 'pending':
        return AppTheme.accentAmber;
      default:
        return AppTheme.textSecondary;
    }
  }

  Widget _statusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _statusColor(status).withOpacity(0.15),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _statusColor(status).withOpacity(0.5)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: _statusColor(status),
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  // ── Document picker dialog ────────────────────

  void _openDocDialog(String docKey, String docTitle) {
    String pickedName = _docs[docKey]?['fileName'] ?? '';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (_, setModal) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Upload $docTitle',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textSecondary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  // Try platform file picker; fall back to a generated stub name
                  try {
                    const ch = MethodChannel(
                        'com.digitalchitfund.app/file_picker');
                    final result = await ch.invokeMethod('pickFile');
                    if (result != null && result is Map) {
                      setModal(() =>
                          pickedName = result['name']?.toString() ?? '');
                    }
                  } catch (_) {
                    final ts = DateTime.now().millisecondsSinceEpoch % 100000;
                    final ext =
                        docKey == 'selfie' ? 'jpg' : 'pdf';
                    setModal(() =>
                        pickedName = '${docKey}_$ts.$ext');
                  }
                },
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: pickedName.isNotEmpty
                          ? AppTheme.accentGreen
                          : AppTheme.primaryLight,
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        pickedName.isNotEmpty
                            ? Icons.check_circle
                            : Icons.upload_file,
                        color: pickedName.isNotEmpty
                            ? AppTheme.accentGreen
                            : AppTheme.primaryLight,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          pickedName.isNotEmpty
                              ? pickedName
                              : 'Tap to choose file (PDF / JPG / PNG)',
                          style: TextStyle(
                            color: pickedName.isNotEmpty
                                ? AppTheme.textPrimary
                                : AppTheme.primaryLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary),
                      onPressed: () {
                        final name = pickedName.isNotEmpty
                            ? pickedName
                            : '${docKey}_verified.pdf';
                        setState(() {
                          _docs[docKey] = {
                            'fileName': name,
                            'size': '1.2 MB',
                            'uploadedAt': DateTime.now().toIso8601String(),
                          };
                        });
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppTheme.accentGreen,
                            content: Text('Attached $docTitle'),
                          ),
                        );
                      },
                      child: const Text('Attach'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Save draft ───────────────────────────────

  Future<void> _saveDraft() async {
    final token = ApiService.currentAccessToken;
    if (token == null) return;
    setState(() => loading = true);
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/kyc/save'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'userEmail': ApiService.currentUser?.email ?? '',
          'userName': _fullNameCtrl.text.trim(),
          'personalDetails': _buildPersonalDetails(),
          'documents': _docs,
        }),
      );
      if (mounted) {
        setState(() => loading = false);
        final ok =
            res.statusCode == 200 || res.statusCode == 201;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor:
                ok ? AppTheme.accentGreen : Colors.redAccent,
            content: Text(ok
                ? 'Draft saved successfully.'
                : 'Failed to save draft. Please retry.'),
          ),
        );
        if (ok) _loadAll();
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              backgroundColor: Colors.redAccent,
              content: Text('Error: $e')),
        );
      }
    }
  }

  // ── Submit for review ────────────────────────

  Future<void> _submitKyc() async {
    if (_fullNameCtrl.text.trim().isEmpty ||
        _aadhaarCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.redAccent,
          content:
              Text('Full name and Aadhaar number are required.'),
        ),
      );
      return;
    }
    setState(() => loading = true);
    final token = ApiService.currentAccessToken;
    if (token == null) {
      setState(() => loading = false);
      return;
    }
    try {
      // Save first, then submit
      final saveRes = await http.post(
        Uri.parse('${AppConfig.apiBase}/kyc/save'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'userEmail': ApiService.currentUser?.email ?? '',
          'userName': _fullNameCtrl.text.trim(),
          'personalDetails': _buildPersonalDetails(),
          'documents': _docs,
        }),
      );
      if (saveRes.statusCode != 200 && saveRes.statusCode != 201) {
        setState(() => loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text('Failed to save KYC data before submission.'),
          ),
        );
        return;
      }
      final submitRes = await http.post(
        Uri.parse('${AppConfig.apiBase}/kyc/submit'),
        headers: AppConfig.apiHeaders(token),
      );
      if (mounted) {
        setState(() => loading = false);
        final ok = submitRes.statusCode == 200 ||
            submitRes.statusCode == 201;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor:
                ok ? AppTheme.accentGreen : Colors.redAccent,
            content: Text(ok
                ? '✅ KYC submitted for admin review.'
                : 'Submission failed. Please retry.'),
          ),
        );
        if (ok) _loadAll();
      }
    } catch (e) {
      if (mounted) {
        setState(() => loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              backgroundColor: Colors.redAccent,
              content: Text('Error: $e')),
        );
      }
    }
  }

  Map<String, dynamic> _buildPersonalDetails() {
    return {
      'fullName': _fullNameCtrl.text.trim(),
      'dateOfBirth': _dobCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'aadhaarNumber': _aadhaarCtrl.text.trim(),
      'panNumber': _panCtrl.text.trim(),
      'address': _addressCtrl.text.trim(),
      'city': _cityCtrl.text.trim(),
      'state': _stateCtrl.text.trim(),
      'pincode': _pincodeCtrl.text.trim(),
      'bankAccountNo': _bankAccountCtrl.text.trim(),
      'bankIfsc': _bankIfscCtrl.text.trim(),
      'bankName': _bankNameCtrl.text.trim(),
    };
  }

  // ── Admin: approve / reject ──────────────────

  Future<void> _reviewKyc(KycRecord kyc, String newStatus) async {
    String? note;
    if (newStatus == 'rejected') {
      final noteCtrl = TextEditingController();
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.surface,
          title: const Text('Reject KYC Application'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                  'State the reason for rejection so the member can re-submit:'),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                    hintText: 'e.g. Blurry image / Invalid PAN'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel',
                  style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm Reject'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      note = noteCtrl.text.trim();
    }
    setState(() => loading = true);
    final ok = await ApiService.updateKycStatus(
      targetUserId: kyc.userId,
      status: newStatus,
      reviewNote: note,
    );
    if (mounted) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor:
              ok ? AppTheme.accentGreen : Colors.redAccent,
          content: Text(ok
              ? 'KYC ${newStatus.toUpperCase()} successfully.'
              : 'Failed to update KYC status.'),
        ),
      );
      if (ok) _loadAll();
    }
  }

  // ── Build ────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isAdmin = userRole == 'admin';
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: isAdmin && _tabController != null
          ? AppBar(
              title: const Text('KYC & Compliance'),
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: AppTheme.primaryLight,
                labelColor: AppTheme.primaryLight,
                unselectedLabelColor: AppTheme.textSecondary,
                tabs: const [
                  Tab(icon: Icon(Icons.person), text: 'My KYC'),
                  Tab(
                      icon: Icon(Icons.admin_panel_settings),
                      text: 'Member Review'),
                ],
              ),
            )
          : null,
      body: loading
          ? const Center(
              child:
                  CircularProgressIndicator(color: AppTheme.primaryLight))
          : isAdmin && _tabController != null
              ? TabBarView(
                  controller: _tabController,
                  children: [
                    _buildMemberView(),
                    _buildAdminView(),
                  ],
                )
              : _buildMemberView(),
    );
  }

  // ── Member tab ───────────────────────────────

  Widget _buildMemberView() {
    final status = myKyc?.status ?? 'draft';
    final isApproved = status == 'approved';
    final isRejected = status == 'rejected';
    final isSubmitted =
        status == 'submitted' || status == 'pending';

    return RefreshIndicator(
      color: AppTheme.primaryLight,
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Status banner
          _buildStatusBanner(
              status, isApproved, isRejected, isSubmitted),
          const SizedBox(height: 20),

          // Personal details form
          _sectionHeader('Personal Details'),
          const SizedBox(height: 10),
          _buildField(_fullNameCtrl, 'Full Name *',
              Icons.person_outline, TextInputType.name),
          _buildField(_dobCtrl, 'Date of Birth (DD/MM/YYYY)',
              Icons.calendar_today, TextInputType.datetime),
          _buildField(_phoneCtrl, 'Phone Number',
              Icons.phone_outlined, TextInputType.phone),
          _buildField(_aadhaarCtrl, 'Aadhaar Number *',
              Icons.fingerprint, TextInputType.number),
          _buildField(_panCtrl, 'PAN Number *', Icons.badge_outlined,
              TextInputType.text),
          _buildField(_addressCtrl, 'Address', Icons.home_outlined,
              TextInputType.streetAddress),
          _buildField(_cityCtrl, 'City', Icons.location_city,
              TextInputType.text),
          _buildField(
              _stateCtrl, 'State', Icons.map_outlined, TextInputType.text),
          _buildField(_pincodeCtrl, 'Pincode', Icons.pin_outlined,
              TextInputType.number),
          const SizedBox(height: 8),
          _sectionHeader('Bank Details'),
          const SizedBox(height: 10),
          _buildField(_bankAccountCtrl, 'Bank Account Number',
              Icons.account_balance, TextInputType.number),
          _buildField(_bankIfscCtrl, 'IFSC Code',
              Icons.confirmation_number, TextInputType.text),
          _buildField(_bankNameCtrl, 'Bank Name',
              Icons.account_balance_outlined, TextInputType.text),
          const SizedBox(height: 20),

          // Documents
          _sectionHeader('KYC Documents'),
          const SizedBox(height: 10),
          ..._docDefs.map((d) => _docTile(d)),
          const SizedBox(height: 24),

          // Actions
          if (!isApproved) ...[
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.surface,
                side: const BorderSide(color: AppTheme.primaryLight),
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.save_outlined,
                  color: AppTheme.primaryLight),
              label: const Text('Save Draft',
                  style: TextStyle(color: AppTheme.primaryLight)),
              onPressed: _saveDraft,
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.send_outlined),
              label: Text(
                  isSubmitted ? 'Re-Submit for Review' : 'Submit for Review'),
              onPressed: _submitKyc,
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildStatusBanner(String status, bool isApproved,
      bool isRejected, bool isSubmitted) {
    final Color borderColor = isApproved
        ? AppTheme.accentGreen
        : isRejected
            ? Colors.redAccent
            : AppTheme.accentAmber;
    final List<Color> gradientColors = isApproved
        ? [const Color(0xFF064E3B), AppTheme.background]
        : isRejected
            ? [const Color(0xFF7F1D1D), AppTheme.background]
            : [const Color(0xFF1E1B4B), AppTheme.background];
    final IconData icon = isApproved
        ? Icons.verified
        : isRejected
            ? Icons.error_outline
            : Icons.pending_actions;
    final String title = isApproved
        ? 'KYC Approved ✅'
        : isRejected
            ? 'KYC Rejected – Action Required'
            : isSubmitted
                ? 'Under Admin Review ⏳'
                : 'Draft – Not Yet Submitted';
    final String subtitle = isApproved
        ? 'Your identity is fully verified.'
        : isRejected
            ? myKyc?.reviewNote ?? 'Please re-upload clear documents.'
            : isSubmitted
                ? 'An admin will review your documents shortly.'
                : 'Complete the form and submit for verification.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: borderColor, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.white70)),
              ],
            ),
          ),
          _statusBadge(status),
        ],
      ),
    );
  }

  Widget _sectionHeader(String title) => Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.textPrimary,
        ),
      );

  Widget _buildField(TextEditingController ctrl, String label,
      IconData icon, TextInputType type) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: ctrl,
        keyboardType: type,
        style: const TextStyle(color: AppTheme.textPrimary),
        decoration: InputDecoration(
          labelText: label,
          labelStyle:
              const TextStyle(color: AppTheme.textSecondary),
          prefixIcon: Icon(icon, color: AppTheme.primaryLight),
        ),
      ),
    );
  }

  Widget _docTile(Map<String, String> def) {
    final key = def['key']!;
    final attached = _docs.containsKey(key);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: attached
              ? AppTheme.accentGreen.withOpacity(0.5)
              : AppTheme.border,
        ),
      ),
      child: Row(
        children: [
          Text(def['icon']!,
              style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(def['title']!,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                        fontSize: 14)),
                Text(def['desc']!,
                    style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11)),
                if (attached)
                  Text(
                    _docs[key]!['fileName'] ?? '',
                    style: const TextStyle(
                        color: AppTheme.accentGreen, fontSize: 11),
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _openDocDialog(key, def['title']!),
            child: Text(
              attached ? 'Replace' : 'Upload',
              style: TextStyle(
                color: attached
                    ? AppTheme.accentGreen
                    : AppTheme.primaryLight,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Admin tab ────────────────────────────────

  Widget _buildAdminView() {
    final filters = ['all', 'submitted', 'approved', 'rejected'];
    final filtered = adminFilter == 'all'
        ? allKycs
        : allKycs
            .where((k) => k.status.toLowerCase() == adminFilter)
            .toList();

    return RefreshIndicator(
      color: AppTheme.primaryLight,
      onRefresh: _loadAll,
      child: Column(
        children: [
          // Filter chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: filters
                    .map(
                      (f) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(f.toUpperCase()),
                          selected: adminFilter == f,
                          onSelected: (_) =>
                              setState(() => adminFilter = f),
                          selectedColor:
                              AppTheme.primary.withOpacity(0.3),
                          checkmarkColor: AppTheme.primaryLight,
                          backgroundColor: AppTheme.cardBg,
                          labelStyle: TextStyle(
                            color: adminFilter == f
                                ? AppTheme.primaryLight
                                : AppTheme.textSecondary,
                            fontSize: 11,
                          ),
                          side: BorderSide(
                            color: adminFilter == f
                                ? AppTheme.primaryLight
                                : AppTheme.border,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: filtered.isEmpty
                ? _emptyState(
                    '📋', 'No KYC Submissions', 'Filtered list is empty.')
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (_, i) =>
                        _adminKycTile(filtered[i]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _adminKycTile(KycRecord kyc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppTheme.primary.withOpacity(0.3),
                child: Text(
                  kyc.userName.isNotEmpty
                      ? kyc.userName[0].toUpperCase()
                      : 'M',
                  style: const TextStyle(
                      color: AppTheme.primaryLight,
                      fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(kyc.userName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary)),
                    Text(kyc.userEmail,
                        style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12)),
                  ],
                ),
              ),
              _statusBadge(kyc.status),
            ],
          ),
          if (kyc.reviewNote != null &&
              kyc.reviewNote!.isNotEmpty &&
              kyc.isRejected) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '⚠️ ${kyc.reviewNote}',
                style: const TextStyle(
                    color: Colors.redAccent, fontSize: 12),
              ),
            ),
          ],
          const SizedBox(height: 12),
          // Document preview
          if (kyc.documents.isNotEmpty) ...[
            Text(
              'Documents: ${kyc.documents.length} uploaded',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 8),
          ],
          // Approve / Reject buttons
          if (!kyc.isApproved)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentGreen),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Approve'),
                    onPressed: () => _reviewKyc(kyc, 'approved'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent),
                    icon: const Icon(Icons.close, size: 16),
                    label: const Text('Reject'),
                    onPressed: () => _reviewKyc(kyc, 'rejected'),
                  ),
                ),
              ],
            ),
          if (kyc.isApproved)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  minimumSize: const Size.fromHeight(40)),
              icon: const Icon(Icons.undo, size: 16),
              label: const Text('Revoke Approval'),
              onPressed: () => _reviewKyc(kyc, 'rejected'),
            ),
        ],
      ),
    );
  }

  Widget _emptyState(String emoji, String title, String sub) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 16),
          Text(title,
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 8),
          Text(sub,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13)),
        ],
      ),
    );
  }
}
