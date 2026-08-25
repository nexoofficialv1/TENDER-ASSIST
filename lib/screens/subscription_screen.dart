import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../main.dart';
import '../models/entitlement.dart';
import '../services/direct_upi_payment_service.dart';
import '../services/entitlement_service.dart';
import '../theme.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({
    super.key,
    required this.entitlement,
    required this.onRefresh,
  });

  final Entitlement entitlement;
  final Future<void> Function() onRefresh;

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  final _entitlementService = EntitlementService();
  final _paymentService = DirectUpiPaymentService();

  late Future<List<SubscriptionPlan>> _plans;
  DirectUpiSettings? _settings;
  List<PaymentRequest> _requests = const [];
  bool _loading = true;
  bool _refreshing = false;
  String? _busyPlan;

  @override
  void initState() {
    super.initState();
    _plans = _entitlementService.fetchPlans();
    _loadPayments();
  }

  Future<void> _loadPayments() async {
    if (mounted) setState(() => _loading = true);
    try {
      final settings = await _paymentService.fetchSettings();
      final requests = await _paymentService.myRequests();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _requests = requests;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _money(int paise) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: paise % 100 == 0 ? 0 : 2,
    ).format(paise / 100);
  }

  String _status(String value) => switch (value) {
        'initiated' => 'Payment started',
        'pending_review' => 'Waiting for verification',
        'approved' => 'Approved',
        'rejected' => 'Rejected',
        _ => value,
      };

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      setState(() => _plans = _entitlementService.fetchPlans());
      await _loadPayments();
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<String?> _askUtr(
    DirectUpiPaymentSession session,
    bool launched,
  ) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Submit UPI Transaction ID / UTR'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                launched
                    ? 'Complete payment in the UPI app, then return here.'
                    : 'Pay manually to the UPI ID below, then enter the UTR.',
              ),
              const SizedBox(height: 12),
              Text(
                'Amount: ${_money(session.amountPaise)}',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'UPI ID: ${session.upiId}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Copy UPI ID',
                    onPressed: () => Clipboard.setData(
                      ClipboardData(text: session.upiId),
                    ),
                    icon: const Icon(Icons.copy_outlined),
                  ),
                ],
              ),
              Text(
                'Order: ${session.orderRef}',
                style: const TextStyle(
                  color: TenderColors.muted,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'UPI Transaction ID / UTR',
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Access activates only after Admin verifies the payment credit.',
                style: TextStyle(
                  color: TenderColors.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Submit Later'),
          ),
          FilledButton(
            onPressed: () {
              final value = controller.text.trim();
              if (value.length >= 8) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: const Text('Submit UTR'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _pay(SubscriptionPlan plan) async {
    final settings = _settings;
    if (settings == null || !settings.isEnabled || settings.upiId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Direct UPI payment is not enabled yet.'),
        ),
      );
      return;
    }

    setState(() => _busyPlan = plan.code);
    try {
      final session = await _paymentService.createPayment(plan);
      final launched = await _paymentService.launchUpi(session);
      if (!mounted) return;
      final utr = await _askUtr(session, launched);
      if (utr != null) {
        await _paymentService.submitUtr(session.requestId, utr);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('UTR submitted. Waiting for Admin verification.'),
          ),
        );
      }
      await _loadPayments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('UPI payment could not start: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyPlan = null);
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
                Image.asset(
                  'assets/brand/tender_assist_logo.png',
                  width: 155,
                  height: 62,
                  fit: BoxFit.contain,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: () => supabase.auth.signOut(),
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.workspace_premium_outlined,
                      size: 42,
                      color: TenderColors.teal,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      widget.entitlement.isTrial
                          ? '14-Day Full Free Trial'
                          : 'Tender Assist Subscription',
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      widget.entitlement.isTrial
                          ? '${widget.entitlement.trialDaysRemaining} trial days remaining.'
                          : 'Pay directly by UPI. No gateway and no automatic debit.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: TenderColors.muted),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Choose a Plan',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            FutureBuilder<List<SubscriptionPlan>>(
              future: _plans,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                final plans = snapshot.data ?? const <SubscriptionPlan>[];
                return Column(
                  children: plans
                      .map(
                        (plan) => _PlanCard(
                          plan: plan,
                          price: _money(plan.amountPaise ?? 0),
                          enabled: _settings?.isEnabled == true,
                          busy: _busyPlan == plan.code,
                          onPay: () => _pay(plan),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 18),
            const Text(
              'Payment Status',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_requests.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No UPI payment request yet.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ..._requests.take(5).map(
                    (request) => Card(
                      child: ListTile(
                        leading: Icon(
                          request.status == 'approved'
                              ? Icons.check_circle_outline
                              : request.status == 'rejected'
                                  ? Icons.cancel_outlined
                                  : Icons.schedule_outlined,
                        ),
                        title: Text(
                          '${_money(request.amountPaise)} • ${request.planCode}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${_status(request.status)}\n'
                          'Order: ${request.orderRef}'
                          '${request.utr == null ? '' : '\nUTR: ${request.utr}'}',
                        ),
                        isThreeLine: request.utr != null,
                      ),
                    ),
                  ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _refreshing ? null : _refresh,
              icon: const Icon(Icons.refresh),
              label: Text(
                _refreshing
                    ? 'Checking…'
                    : 'Refresh Payment / Subscription',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Monthly ₹999 • Yearly launch ₹8,999.10 (10% off ₹9,999)\n'
              'Direct UPI • Manual verification • No auto-renewal',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: TenderColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.price,
    required this.enabled,
    required this.busy,
    required this.onPay,
  });

  final SubscriptionPlan plan;
  final String price;
  final bool enabled;
  final bool busy;
  final VoidCallback onPay;

  @override
  Widget build(BuildContext context) {
    final launch = plan.code == 'indus_yearly_launch';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (launch)
              const Chip(
                label: Text('LAUNCH OFFER • 10% OFF'),
              ),
            Text(
              launch ? 'Yearly' : plan.name,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (launch)
              const Text(
                '₹9,999 standard',
                style: TextStyle(
                  color: TenderColors.muted,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            Text(
              '$price / ${plan.billingPeriod == 'yearly' ? 'year' : 'month'}',
              style: const TextStyle(
                color: TenderColors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: enabled && !busy ? onPay : null,
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: Text(busy ? 'Starting UPI…' : 'Pay Directly by UPI'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
