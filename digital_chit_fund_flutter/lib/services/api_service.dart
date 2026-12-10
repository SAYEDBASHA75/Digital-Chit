import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/config.dart';
import '../models/chit_group.dart';
import '../models/transaction_item.dart';
import '../models/member_item.dart';
import '../models/kyc_record.dart';
import '../models/bid_item.dart';

/// All writes go through Supabase Edge Functions (same as the Expo app).
/// Direct table writes are blocked by RLS – we must use the server-side functions.
class ApiService {
  static final SupabaseClient supabase = Supabase.instance.client;

  static String? get currentAccessToken =>
      supabase.auth.currentSession?.accessToken;

  static User? get currentUser => supabase.auth.currentUser;

  // ─────────────────────────────────────────────
  // READ – Edge Function wrappers
  // ─────────────────────────────────────────────

  /// Fetch user's joined groups
  static Future<List<ChitGroup>> fetchGroups() async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/groups'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['groups'] as List? ?? [];
        return list.map((g) => ChitGroup.fromJson(g)).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Browse all available chit groups (public catalog)
  static Future<List<ChitGroup>> browseAllGroups() async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/groups/browse'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['groups'] as List? ?? [];
        return list.map((g) => ChitGroup.fromJson(g)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<List<TransactionItem>> fetchTransactions() async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/transactions'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['transactions'] as List? ?? [];
        return list.map((t) => TransactionItem.fromJson(t)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<List<MemberItem>> searchMembers(String query) async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final url =
          '${AppConfig.apiBase}/users/search?q=${Uri.encodeComponent(query.trim())}';
      final res = await http.get(
        Uri.parse(url),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = (data['users'] ?? data) as List? ?? [];
        return list.map((u) => MemberItem.fromJson(u)).toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>> fetchGroupDetails(String groupId) async {
    final token = currentAccessToken;
    if (token == null) return {};
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/members'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return {};
  }

  static Future<String> fetchUserRole() async {
    final token = currentAccessToken;
    if (token == null) return 'member';
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/auth/profile'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['role'] == 'admin' ? 'admin' : 'member';
      }
    } catch (_) {}
    return 'member';
  }

  // ─────────────────────────────────────────────
  // WRITE & GROUP ACTIONS
  // ─────────────────────────────────────────────

  /// Creates a new chit group and generates an invite code.
  static Future<Map<String, dynamic>> createGroupWithCode({
    required String name,
    required int totalAmount,
    required int monthlyContribution,
    required int duration,
    int? totalMembers,
    String? nextBidDate,
    String? organizerUpiId,
    String? organizerName,
  }) async {
    final token = currentAccessToken;
    if (token == null) return {'success': false, 'error': 'Not authenticated'};
    try {
      final calculatedMembers = totalMembers ??
          (monthlyContribution > 0 ? (totalAmount ~/ monthlyContribution) : duration);
      final membersCount = calculatedMembers < 2 ? 2 : calculatedMembers;

      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/groups'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'name': name,
          'totalAmount': totalAmount,
          'monthlyContribution': monthlyContribution,
          'duration': duration,
          'totalMembers': membersCount,
          'nextBidDate': nextBidDate,
          'organizerUpiId': organizerUpiId ?? '',
          'organizerName': organizerName ?? 'Admin Organizer',
        }),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        final group = data['group'] as Map<String, dynamic>? ?? {};
        final id = group['id']?.toString() ?? '';
        final code = group['inviteCode']?.toString() ??
            (id.replaceAll('-', '').length >= 6
                ? id.replaceAll('-', '').substring(0, 6).toUpperCase()
                : id.toUpperCase());
        return {'success': true, 'group': group, 'inviteCode': code, 'groupId': id};
      } else {
        final data = jsonDecode(res.body);
        return {'success': false, 'error': data['error'] ?? 'Server error'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Legacy wrapper for backwards compatibility
  static Future<bool> createGroup({
    required String name,
    required int totalAmount,
    required int monthlyContribution,
    required int duration,
    String? nextBidDate,
    String? organizerUpiId,
  }) async {
    final res = await createGroupWithCode(
      name: name,
      totalAmount: totalAmount,
      monthlyContribution: monthlyContribution,
      duration: duration,
      nextBidDate: nextBidDate,
      organizerUpiId: organizerUpiId,
    );
    return res['success'] == true;
  }

  /// Join a chit group using 6-8 char alphanumeric join code
  static Future<Map<String, dynamic>> joinGroupByCode(String inviteCode) async {
    final token = currentAccessToken;
    if (token == null) return {'success': false, 'error': 'Not authenticated'};
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/groups/join'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({'inviteCode': inviteCode.trim().toUpperCase()}),
      );

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 || res.statusCode == 201) {
        return {'success': true, 'message': data['message'] ?? 'Joined successfully!'};
      } else {
        return {'success': false, 'error': data['error'] ?? 'Invalid code or group not found'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Records a UPI payment attempt.
  static Future<bool> recordPayment({
    required String groupId,
    required String groupName,
    required int amount,
    String? utrNumber,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/payments'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'groupId': groupId,
          'groupName': groupName,
          'amount': amount,
          'utrNumber': utrNumber ?? '',
          'paymentMethod': 'upi',
          'status': 'pending',
        }),
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // LIVE AUCTION & BIDDING
  // ─────────────────────────────────────────────

  /// Places an auction bid (sends both bidAmount and discountAmount)
  static Future<bool> placeBid({
    required String groupId,
    required String groupName,
    required int discountAmount,
    int month = 1,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/bids'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'bidAmount': discountAmount,
          'discountAmount': discountAmount,
          'groupName': groupName,
          'month': month,
        }),
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  /// Fetch all bids for a group auction
  static Future<List<BidItem>> fetchGroupBids(String groupId, {Map<String, String>? memberNames}) async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/bids'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['bids'] as List? ?? [];
        return list.map((b) {
          final bMap = b as Map<String, dynamic>;
          final uId = bMap['userId']?.toString() ?? '';
          final fallbackName = memberNames?[uId];
          return BidItem.fromJson(bMap, fallbackName: fallbackName);
        }).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Admin resolves the auction and declares lowest bid as winner
  static Future<Map<String, dynamic>> resolveAuction(String groupId) async {
    final token = currentAccessToken;
    if (token == null) return {'success': false, 'error': 'Not authenticated'};
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/bids/resolve'),
        headers: AppConfig.apiHeaders(token),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'error': data['error'] ?? 'Auction resolve failed'};
      }
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Fetch winner announcement for the current cycle
  static Future<Map<String, dynamic>?> fetchGroupWinner(String groupId, {int? month}) async {
    final token = currentAccessToken;
    if (token == null) return null;
    try {
      final url = month != null
          ? '${AppConfig.apiBase}/groups/$groupId/winner?month=$month'
          : '${AppConfig.apiBase}/groups/$groupId/winner';
      final res = await http.get(
        Uri.parse(url),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['announcement'] as Map<String, dynamic>?;
      }
    } catch (_) {}
    return null;
  }

  /// Requests to join a group.
  static Future<bool> requestJoinGroup({
    required String groupId,
    required String groupName,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/join'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({'groupName': groupName}),
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // KYC & DOCUMENT VERIFICATION
  // ─────────────────────────────────────────────

  /// Member: Fetch current user's KYC record
  static Future<KycRecord?> fetchMyKyc() async {
    final token = currentAccessToken;
    if (token == null) return null;
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/kyc/my'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['kyc'] != null) {
          return KycRecord.fromJson(data['kyc']);
        }
      }
    } catch (_) {}
    return null;
  }

  /// Member: Save & submit KYC details, ITN number, and document files
  static Future<bool> saveAndSubmitKyc({
    required String itnNumber,
    required String fullName,
    String? phone,
    String? address,
    required Map<String, dynamic> documents,
  }) async {
    final token = currentAccessToken;
    final user = currentUser;
    if (token == null || user == null) return false;
    try {
      // 1. Save KYC details
      final saveRes = await http.post(
        Uri.parse('${AppConfig.apiBase}/kyc/save'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'userEmail': user.email ?? '',
          'userName': fullName,
          'personalDetails': {
            'itn': itnNumber,
            'idNumber': itnNumber,
            'fullName': fullName,
            'phone': phone ?? '',
            'address': address ?? '',
          },
          'documents': documents,
        }),
      );

      if (saveRes.statusCode != 200 && saveRes.statusCode != 201) {
        return false;
      }

      // 2. Submit KYC for admin review
      final submitRes = await http.post(
        Uri.parse('${AppConfig.apiBase}/kyc/submit'),
        headers: AppConfig.apiHeaders(token),
      );

      return submitRes.statusCode == 200 || submitRes.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  /// Member Portal: View ONLY Admin Documents & compliance certificates
  static Future<KycRecord?> fetchAdminKyc() async {
    final token = currentAccessToken;
    if (token == null) return null;
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/kyc/admin'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['kyc'] != null) {
          return KycRecord.fromJson(data['kyc']);
        }
      }
    } catch (_) {}
    return null;
  }

  /// Admin Portal: View all member KYC records
  static Future<List<KycRecord>> fetchAllKycs() async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/kyc/all'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['kycs'] as List? ?? [];
        return list.map((k) => KycRecord.fromJson(k)).toList();
      }
    } catch (_) {}
    return [];
  }

  /// Admin Portal: Approve or Reject a member's KYC submission
  static Future<bool> updateKycStatus({
    required String targetUserId,
    required String status, // 'approved' or 'rejected'
    String? reviewNote,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.patch(
        Uri.parse('${AppConfig.apiBase}/kyc/$targetUserId/status'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'status': status,
          'reviewNote': reviewNote ?? '',
        }),
      );
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Backward compatible wrapper
  static Future<bool> submitKycDocument({
    required String documentType,
    required String documentNumber,
  }) async {
    final user = currentUser;
    return saveAndSubmitKyc(
      itnNumber: documentNumber,
      fullName: user?.userMetadata?['name'] ?? user?.email ?? 'User',
      documents: {
        documentType: {
          'docType': documentType,
          'docNumber': documentNumber,
          'status': 'submitted',
          'uploadedAt': DateTime.now().toIso8601String(),
        }
      },
    );
  }

  static Future<void> recordLoginEvent() async {
    final token = currentAccessToken;
    if (token == null) return;
    try {
      await http.get(
        Uri.parse('${AppConfig.apiBase}/auth/profile'),
        headers: AppConfig.apiHeaders(token),
      );
    } catch (_) {}
  }

  // ─────────────────────────────────────────────
  // NEW METHODS – added for expanded screens
  // ─────────────────────────────────────────────

  /// Update the authenticated user's display name and phone number.
  static Future<Map<String, dynamic>> updateProfile({
    required String name,
    String? phone,
  }) async {
    final token = currentAccessToken;
    if (token == null) return {'success': false, 'error': 'Not authenticated'};
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/auth/profile-update'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({'name': name, if (phone != null) 'phone': phone}),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 || res.statusCode == 204) {
        return {'success': true};
      }
      return {'success': false, 'error': data['error'] ?? 'Update failed'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }

  /// Submit a UTR payment proof for a contribution in a group.
  static Future<bool> submitUtr({
    required String groupId,
    required String utrNumber,
    required int month,
    required int amount,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/utr'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'utrNumber': utrNumber,
          'month': month,
          'amount': amount,
        }),
      );
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  /// Fetch all contributions for a group (admin or member scoped by server).
  static Future<List<Map<String, dynamic>>> fetchContributions({
    required String groupId,
  }) async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/contributions'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['contributions'] as List? ??
            data['data'] as List? ??
            (data is List ? data : []);
        return List<Map<String, dynamic>>.from(list);
      }
    } catch (_) {}
    return [];
  }

  /// Fetch pending join requests for a group (admin only).
  static Future<List<Map<String, dynamic>>> fetchJoinRequests({
    required String groupId,
  }) async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/join-requests'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['requests'] as List? ??
            data['joinRequests'] as List? ??
            (data is List ? data : []);
        return List<Map<String, dynamic>>.from(list);
      }
    } catch (_) {}
    return [];
  }

  /// Accept or reject a join request. [action] must be 'accept' or 'reject'.
  static Future<bool> respondJoinRequest({
    required String groupId,
    required String userId,
    required String action,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/join-requests/$userId/$action'),
        headers: AppConfig.apiHeaders(token),
      );
      return res.statusCode == 200 || res.statusCode == 201 || res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Remove a member from a group (admin only).
  static Future<bool> removeMember({
    required String groupId,
    required String userId,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.delete(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/members/$userId'),
        headers: AppConfig.apiHeaders(token),
      );
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Fetch all winner announcements for a group.
  static Future<Map<String, dynamic>?> fetchGroupWinnerHistory(String groupId) async {
    final token = currentAccessToken;
    if (token == null) return null;
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/winners'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>?;
      }
    } catch (_) {}
    return null;
  }

  /// Change the authenticated user's password via the edge function.
  static Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/auth/change-password'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        }),
      );
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Fetch aggregate statistics for the authenticated user's profile.
  static Future<Map<String, dynamic>> fetchProfileStats() async {
    final token = currentAccessToken;
    if (token == null) return {};
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/auth/profile-stats'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
    } catch (_) {}
    return {};
  }

  /// Admin verify a member's UTR submission for a contribution.
  static Future<bool> verifyUtr({
    required String groupId,
    required String userId,
  }) async {
    final token = currentAccessToken;
    if (token == null) return false;
    try {
      final res = await http.patch(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/utr/$userId/verify'),
        headers: AppConfig.apiHeaders(token),
      );
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  /// Fetch members for a specific group.
  static Future<List<Map<String, dynamic>>> fetchGroupMembers(String groupId) async {
    final token = currentAccessToken;
    if (token == null) return [];
    try {
      final res = await http.get(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/members'),
        headers: AppConfig.apiHeaders(token),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['members'] as List? ?? (data is List ? data : []);
        return List<Map<String, dynamic>>.from(list);
      }
    } catch (_) {}
    return [];
  }

  /// Add a new member to a group or sign them up (admin only).
  static Future<Map<String, dynamic>> addMemberToGroup({
    required String groupId,
    required String name,
    required String email,
    required String phone,
    required String password,
    String role = 'member',
  }) async {
    final token = currentAccessToken;
    if (token == null) return {'success': false, 'error': 'Not authenticated'};
    try {
      final res = await http.post(
        Uri.parse('${AppConfig.apiBase}/groups/$groupId/members'),
        headers: AppConfig.apiHeaders(token),
        body: jsonEncode({
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
          'role': role,
        }),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 || res.statusCode == 201) {
        return {'success': true};
      }
      return {'success': false, 'error': data['error'] ?? 'Failed to add member'};
    } catch (e) {
      return {'success': false, 'error': e.toString()};
    }
  }
}
