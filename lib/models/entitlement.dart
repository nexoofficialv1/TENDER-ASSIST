class Entitlement {
  const Entitlement({
    required this.effectiveStatus,
    required this.hasFullAccess,
    required this.trialDaysRemaining,
    this.trialStartedAt,
    this.trialEndsAt,
    this.currentPeriodEnd,
    this.graceEndsAt,
    this.autoRenewing,
    this.store,
    this.productId,
    this.paymentProvider,
  });

  final String effectiveStatus;
  final bool hasFullAccess;
  final int trialDaysRemaining;
  final DateTime? trialStartedAt;
  final DateTime? trialEndsAt;
  final DateTime? currentPeriodEnd;
  final DateTime? graceEndsAt;
  final bool? autoRenewing;
  final String? store;
  final String? productId;
  final String? paymentProvider;

  bool get isTrial => effectiveStatus == 'trial';
  bool get isPaid => effectiveStatus == 'active' || effectiveStatus == 'grace';

  factory Entitlement.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    return Entitlement(
      effectiveStatus: (map['effective_status'] ?? 'expired').toString(),
      hasFullAccess: map['has_full_access'] == true,
      trialDaysRemaining: (map['trial_days_remaining'] as num?)?.toInt() ?? 0,
      trialStartedAt: parseDate(map['trial_started_at']),
      trialEndsAt: parseDate(map['trial_ends_at']),
      currentPeriodEnd: parseDate(map['current_period_end']),
      graceEndsAt: parseDate(map['grace_ends_at']),
      autoRenewing: map['auto_renewing'] as bool?,
      store: map['store']?.toString(),
      productId: map['product_id']?.toString(),
      paymentProvider: map['payment_provider']?.toString(),
    );
  }
}

class SubscriptionPlan {
  const SubscriptionPlan({
    required this.code,
    required this.name,
    required this.billingPeriod,
    required this.currency,
    this.amountPaise,
    this.paymentProvider,
    this.providerPlanId,
  });

  final String code;
  final String name;
  final String billingPeriod;
  final String currency;
  final int? amountPaise;
  final String? paymentProvider;
  final String? providerPlanId;

  String get formattedPrice {
    if (amountPaise == null) return 'Price not configured';
    final rupees = amountPaise! / 100;
    final clean = rupees == rupees.roundToDouble()
        ? rupees.toStringAsFixed(0)
        : rupees.toStringAsFixed(2);
    return '₹$clean / ${billingPeriod == 'yearly' ? 'year' : 'month'}';
  }

  factory SubscriptionPlan.fromMap(Map<String, dynamic> map) {
    return SubscriptionPlan(
      code: map['code'].toString(),
      name: map['name'].toString(),
      billingPeriod: map['billing_period'].toString(),
      currency: (map['currency'] ?? 'INR').toString(),
      amountPaise: (map['amount_paise'] as num?)?.toInt(),
      paymentProvider: map['payment_provider']?.toString(),
      providerPlanId: map['provider_plan_id']?.toString(),
    );
  }
}
