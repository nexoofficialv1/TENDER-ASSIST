import '../main.dart';
import '../models/entitlement.dart';

class EntitlementService {
  Future<Entitlement> fetchMyEntitlement() async {
    final raw = await supabase.rpc('get_my_entitlement');
    if (raw is List && raw.isNotEmpty) {
      return Entitlement.fromMap(Map<String, dynamic>.from(raw.first as Map));
    }
    if (raw is Map) {
      return Entitlement.fromMap(Map<String, dynamic>.from(raw));
    }
    throw StateError('Entitlement response was empty.');
  }

  Future<List<SubscriptionPlan>> fetchPlans() async {
    final raw = await supabase
        .from('subscription_plans')
        .select('code,name,billing_period,amount_paise,currency,payment_provider,provider_plan_id')
        .eq('is_active', true)
        .order('sort_order');
    return (raw as List)
        .map((row) => SubscriptionPlan.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }
}
