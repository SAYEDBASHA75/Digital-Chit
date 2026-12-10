import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/config.dart';

/// Calls the AI endpoints through the same Supabase Edge Function proxy
/// used by ApiService. All results are advisory — never block user actions.
class AiService {
  static String? get _token =>
      Supabase.instance.client.auth.currentSession?.accessToken;

  static Uri _uri(String path) => Uri.parse('${AppConfig.apiBase}$path');

  // ─────────────────────────────────────────────
  // KYC
  // ─────────────────────────────────────────────

  /// Quality check for a KYC document image (base64-encoded).
  /// Returns: {label, confidence, issue, colour}
  static Future<Map<String, dynamic>> checkKycQuality(
    String imageBase64,
    String docType,
  ) async {
    try {
      final res = await http.post(
        _uri('/ai/kyc/quality-b64'),
        headers: AppConfig.apiHeaders(_token),
        body: jsonEncode({'imageBase64': imageBase64, 'docType': docType}),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return _errorMap('HTTP ${res.statusCode}');
    } catch (e) {
      return _errorMap(e.toString());
    }
  }

  /// Tampering detection for a KYC document image (base64-encoded).
  /// Returns: {label, anomaly_score, message, disclaimer}
  static Future<Map<String, dynamic>> checkKycTampering(
    String imageBase64,
    String docType,
  ) async {
    try {
      final res = await http.post(
        _uri('/ai/kyc/tampering-b64'),
        headers: AppConfig.apiHeaders(_token),
        body: jsonEncode({'imageBase64': imageBase64, 'docType': docType}),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return _errorMap('HTTP ${res.statusCode}');
    } catch (e) {
      return _errorMap(e.toString());
    }
  }

  /// Full KYC analysis: quality + tampering + duplicate + OCR.
  /// Returns the combined analysis object from the backend.
  static Future<Map<String, dynamic>> fullKycAnalysis(
    String imageBase64,
    String docType,
    String targetUserId,
  ) async {
    try {
      final res = await http.post(
        _uri('/ai/kyc/full-analysis'),
        headers: AppConfig.apiHeaders(_token),
        body: jsonEncode({
          'imageBase64': imageBase64,
          'docType': docType,
          'targetUserId': targetUserId,
        }),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return _errorMap('HTTP ${res.statusCode}');
    } catch (e) {
      return _errorMap(e.toString());
    }
  }

  // ─────────────────────────────────────────────
  // FRAUD DETECTION
  // ─────────────────────────────────────────────

  /// Fraud risk analysis for a bid.
  /// Returns: {label, confidence, message, probabilities, anomaly_score, ...}
  static Future<Map<String, dynamic>> analyseFraud({
    required String userId,
    required String groupId,
    String? bidId,
    required double monthlyContribution,
    required double bidAmount,
    required double groupAvgBid,
    int bidsThisMonth = 1,
    int totalBidsLifetime = 1,
    int monthsSinceLastWin = 99,
    int contributionGapMonths = 0,
    double latePaymentRatio = 0.0,
    double avgDaysLate = 0.0,
    int bidTimingHour = 12,
    int uniqueBidPartners = 0,
    int sameHourBidsInGroup = 0,
    int accountAgeMonths = 12,
    int kycVerified = 1,
  }) async {
    try {
      final body = {
        'userId': userId,
        'groupId': groupId,
        if (bidId != null) 'bidId': bidId,
        'monthlyContribution': monthlyContribution,
        'bidAmount': bidAmount,
        'groupAvgBid': groupAvgBid,
        'bidsThisMonth': bidsThisMonth,
        'totalBidsLifetime': totalBidsLifetime,
        'monthsSinceLastWin': monthsSinceLastWin,
        'contributionGapMonths': contributionGapMonths,
        'latePaymentRatio': latePaymentRatio,
        'avgDaysLate': avgDaysLate,
        'bidTimingHour': bidTimingHour,
        'uniqueBidPartners': uniqueBidPartners,
        'sameHourBidsInGroup': sameHourBidsInGroup,
        'accountAgeMonths': accountAgeMonths,
        'kycVerified': kycVerified,
      };
      final res = await http.post(
        _uri('/ai/fraud/analyse'),
        headers: AppConfig.apiHeaders(_token),
        body: jsonEncode(body),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return _errorMap('HTTP ${res.statusCode}');
    } catch (e) {
      return _errorMap(e.toString());
    }
  }

  // ─────────────────────────────────────────────
  // FINANCIAL SAFETY
  // ─────────────────────────────────────────────

  /// Financial affordability assessment.
  /// Returns: {label, message, factors, derived_values, ...}
  static Future<Map<String, dynamic>> assessFinancialSafety({
    required double monthlyIncome,
    required double monthlyExpenses,
    double existingCommitments = 0,
    required double contributionAmount,
    double bidDiscount = 0,
    int remainingMonths = 12,
    String? groupId,
  }) async {
    try {
      final body = {
        'monthlyIncome': monthlyIncome,
        'monthlyExpenses': monthlyExpenses,
        'existingCommitments': existingCommitments,
        'contributionAmount': contributionAmount,
        'bidDiscount': bidDiscount,
        'remainingMonths': remainingMonths,
        if (groupId != null) 'groupId': groupId,
      };
      final res = await http.post(
        _uri('/ai/financial/assess'),
        headers: AppConfig.apiHeaders(_token),
        body: jsonEncode(body),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return _errorMap('HTTP ${res.statusCode}');
    } catch (e) {
      return _errorMap(e.toString());
    }
  }

  // ─────────────────────────────────────────────
  // ADMIN DASHBOARD
  // ─────────────────────────────────────────────

  /// Fetch the AI monitoring dashboard (admin only).
  static Future<Map<String, dynamic>> fetchDashboard() async {
    try {
      final res = await http.get(
        _uri('/ai/dashboard'),
        headers: AppConfig.apiHeaders(_token),
      );
      if (res.statusCode == 200) {
        return jsonDecode(res.body) as Map<String, dynamic>;
      }
      return _errorMap('HTTP ${res.statusCode}');
    } catch (e) {
      return _errorMap(e.toString());
    }
  }

  // ─────────────────────────────────────────────
  // FRAUD ALERTS
  // ─────────────────────────────────────────────

  /// Acknowledge a fraud alert (admin only).
  static Future<bool> acknowledgeFraudAlert(
    String alertId, {
    String? note,
  }) async {
    try {
      final res = await http.post(
        _uri('/ai/fraud/alerts/$alertId/acknowledge'),
        headers: AppConfig.apiHeaders(_token),
        body: jsonEncode({'note': note ?? ''}),
      );
      return res.statusCode == 200 || res.statusCode == 204;
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────────────────────────────
  // HELPERS
  // ─────────────────────────────────────────────

  static Map<String, dynamic> _errorMap(String message) =>
      {'error': message, 'available': false};
}
