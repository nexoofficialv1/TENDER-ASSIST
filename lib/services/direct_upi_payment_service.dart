import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../models/entitlement.dart';

class DirectUpiSettings {
  const DirectUpiSettings({
    required this.upiId,
    required this.payeeName,
    required this.isEnabled,
  });

  final String? upiId;
  final String payeeName;
  final bool isEnabled;

  factory DirectUpiSettings.fromMap(Map<String, dynamic> map) {
    return DirectUpiSettings(
      upiId: map['upi_id']?.toString(),
      payeeName: (map['payee_name'] ?? 'Tender Assist').toString(),
      isEnabled: map['is_enabled'] == true,
    );
  }
}

class DirectUpiPaymentSession {
  const DirectUpiPaymentSession({
    required this.requestId,
    required this.orderRef,
    required this.planName,
    required this.amountPaise,
    required this.currency,
    required this.upiId,
    required this.payeeName,
  });

  final String requestId;
  final String orderRef;
  final String planName;
  final int amountPaise;
  final String currency;
  final String upiId;
  final String payeeName;

  String get amountText => (amountPaise / 100).toStringAsFixed(2);

  factory DirectUpiPaymentSession.fromMap(Map<String, dynamic> map) {
    return DirectUpiPaymentSession(
      requestId: map['request_id'].toString(),
      orderRef: map['order_ref'].toString(),
      planName: map['plan_name'].toString(),
      amountPaise: (map['amount_paise'] as num).toInt(),
      currency: (map['currency'] ?? 'INR').toString(),
      upiId: map['upi_id'].toString(),
      payeeName: (map['payee_name'] ?? 'Tender Assist').toString(),
    );
  }
}

class PaymentRequest {
  const PaymentRequest({
    required this.id,
    required this.planCode,
    required this.amountPaise,
    required this.orderRef,
    required this.status,
    this.utr,
  });

  final String id;
  final String planCode;
  final int amountPaise;
  final String orderRef;
  final String status;
  final String? utr;

  factory PaymentRequest.fromMap(Map<String, dynamic> map) {
    return PaymentRequest(
      id: map['id'].toString(),
      planCode: map['plan_code'].toString(),
      amountPaise: (map['amount_paise'] as num).toInt(),
      orderRef: map['order_ref'].toString(),
      status: map['status'].toString(),
      utr: map['utr']?.toString(),
    );
  }
}

class DirectUpiPaymentService {
  Future<bool> isAdmin() async {
    final user = supabase.auth.currentUser;
    if (user == null) return false;
    final raw = await supabase.rpc(
      'is_app_admin',
      params: {'p_user_id': user.id},
    );
    return raw == true;
  }

  Future<DirectUpiSettings> fetchSettings() async {
    final raw = await supabase.rpc('get_direct_upi_settings');
    if (raw is List && raw.isNotEmpty) {
      return DirectUpiSettings.fromMap(
        Map<String, dynamic>.from(raw.first as Map),
      );
    }
    if (raw is Map) {
      return DirectUpiSettings.fromMap(Map<String, dynamic>.from(raw));
    }
    return const DirectUpiSettings(
      upiId: null,
      payeeName: 'Tender Assist',
      isEnabled: false,
    );
  }

  Future<DirectUpiPaymentSession> createPayment(
    SubscriptionPlan plan,
  ) async {
    final raw = await supabase.rpc(
      'create_direct_upi_payment',
      params: {'p_plan_code': plan.code},
    );
    if (raw is List && raw.isNotEmpty) {
      return DirectUpiPaymentSession.fromMap(
        Map<String, dynamic>.from(raw.first as Map),
      );
    }
    if (raw is Map) {
      return DirectUpiPaymentSession.fromMap(
        Map<String, dynamic>.from(raw),
      );
    }
    throw StateError('Payment session response was empty.');
  }

  Future<bool> launchUpi(DirectUpiPaymentSession session) {
    final uri = Uri(
      scheme: 'upi',
      host: 'pay',
      queryParameters: {
        'pa': session.upiId,
        'pn': session.payeeName,
        'am': session.amountText,
        'cu': session.currency,
        'tn': 'Tender Assist ${session.orderRef}',
        'tr': session.orderRef,
      },
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> submitUtr(String requestId, String utr) async {
    await supabase.rpc(
      'submit_direct_upi_utr',
      params: {
        'p_request_id': requestId,
        'p_utr': utr,
      },
    );
  }

  Future<List<PaymentRequest>> myRequests() async {
    final rows = await supabase
        .from('payment_requests')
        .select('id,plan_code,amount_paise,order_ref,utr,status')
        .order('created_at', ascending: false)
        .limit(20);
    return (rows as List)
        .map((row) => PaymentRequest.fromMap(
              Map<String, dynamic>.from(row as Map),
            ))
        .toList();
  }

  Future<void> updateSettings({
    required String upiId,
    required String payeeName,
    required bool enabled,
  }) async {
    await supabase.rpc(
      'admin_update_direct_upi_settings',
      params: {
        'p_upi_id': upiId,
        'p_payee_name': payeeName,
        'p_is_enabled': enabled,
      },
    );
  }

  Future<List<Map<String, dynamic>>> pendingApprovals() async {
    final raw = await supabase.rpc(
      'admin_list_payment_requests',
      params: {'p_status': 'pending_review'},
    );
    return (raw as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<Map<String, dynamic>> reviewPayment({
    required String requestId,
    required bool approve,
    String? reason,
  }) async {
    final raw = await supabase.rpc(
      'admin_review_direct_upi_payment',
      params: {
        'p_request_id': requestId,
        'p_approve': approve,
        'p_rejection_reason': reason,
      },
    );
    if (raw is List && raw.isNotEmpty) {
      return Map<String, dynamic>.from(raw.first as Map);
    }
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return <String, dynamic>{};
  }
}
