import 'package:flutter/material.dart';

import '../main.dart';
import '../models/entitlement.dart';
import '../services/entitlement_service.dart';
import '../theme.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key, required this.entitlement, required this.onRefresh});

  final Entitlement entitlement;
  final Future<void> Function() onRefresh;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  final _service = EntitlementService();
  late Future<List<SubscriptionPlan>> _plans;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _plans = _service.fetchPlans();
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
          children: [
            Row(
              children: [
                Image.asset('assets/brand/tender_assist_logo.png', width: 155, height: 62, fit: BoxFit.contain),
                const Spacer(),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: () => supabase.auth.signOut(),
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: TenderColors.line),
              ),
              child: const Column(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: Color(0xFFFFF1DF),
                    child: Icon(Icons.lock_clock_outlined, color: TenderColors.orange, size: 34),
                  ),
                  SizedBox(height: 14),
                  Text('Free Trial Completed', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: TenderColors.ink)),
                  SizedBox(height: 8),
                  Text(
                    'Tender Assist-এর premium features ব্যবহার চালিয়ে যেতে subscription active করুন। আপনার আগের profile ও documents মুছে যাবে না।',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: TenderColors.muted, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('Choose a Plan', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 10),
            FutureBuilder<List<SubscriptionPlan>>(
              future: _plans,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
                }
                final plans = snapshot.data ?? const <SubscriptionPlan>[];
                if (plans.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1FAFF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFD8ECFA)),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Indus Appstore subscription setup in progress', style: TextStyle(fontWeight: FontWeight.w900, color: TenderColors.navy)),
                        SizedBox(height: 7),
                        Text('Monthly/Yearly price এবং payment gateway merchant credentials release-এর আগে server থেকে configure করা হবে। App update না করেও plan/price চালু করা যাবে.', style: TextStyle(color: TenderColors.muted, height: 1.4)),
                      ],
                    ),
                  );
                }
                return Column(
                  children: plans.map((plan) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _PlanCard(plan: plan),
                  )).toList(),
                );
              },
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _refreshing ? null : _refresh,
              icon: const Icon(Icons.refresh),
              label: Text(_refreshing ? 'Checking…' : 'Restore / Refresh Subscription'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
            const SizedBox(height: 12),
            const Text(
              'Distribution target: Indus Appstore. Payment verification will be server-side before entitlement is activated.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: TenderColors.muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});

  final SubscriptionPlan plan;

  @override
  Widget build(BuildContext context) {
    final ready = plan.amountPaise != null && plan.providerPlanId != null;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: TenderColors.teal.withValues(alpha: .12),
              child: const Icon(Icons.workspace_premium_outlined, color: TenderColors.teal),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                  const SizedBox(height: 3),
                  Text(plan.formattedPrice, style: const TextStyle(color: TenderColors.muted)),
                ],
              ),
            ),
            FilledButton(
              onPressed: ready ? () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Secure checkout will open here after merchant credentials are connected.')));
              } : null,
              child: const Text('Subscribe'),
            ),
          ],
        ),
      ),
    );
  }
}
