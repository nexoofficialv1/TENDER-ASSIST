import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../services/direct_upi_payment_service.dart';
import '../theme.dart';

class DirectUpiAdminScreen extends StatefulWidget {
  const DirectUpiAdminScreen({super.key});

  @override
  State<DirectUpiAdminScreen> createState() => _DirectUpiAdminScreenState();
}

class _DirectUpiAdminScreenState extends State<DirectUpiAdminScreen> {
  final _service = DirectUpiPaymentService();
  final _upi = TextEditingController();
  final _name = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  bool _enabled = false;
  bool _admin = false;
  List<Map<String, dynamic>> _pending = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _upi.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final admin = await _service.isAdmin();
      if (!admin) {
        if (mounted) setState(() => _admin = false);
        return;
      }
      final settings = await _service.fetchSettings();
      final pending = await _service.pendingApprovals();
      if (!mounted) return;
      _upi.text = settings.upiId ?? '';
      _name.text = settings.payeeName;
      setState(() {
        _admin = true;
        _enabled = settings.isEnabled;
        _pending = pending;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _money(dynamic paise) {
    final value = (paise as num?)?.toInt() ?? 0;
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: value % 100 == 0 ? 0 : 2,
    ).format(value / 100);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await _service.updateSettings(
        upiId: _upi.text.trim(),
        payeeName: _name.text.trim(),
        enabled: _enabled,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('UPI settings saved.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save settings: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _review(Map<String, dynamic> item, bool approve) async {
    if (approve) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Approve payment?'),
          content: Text(
            'Verify the credit in your bank/UPI app first.\n\n'
            'Amount: ${_money(item['amount_paise'])}\n'
            'UTR: ${item['utr'] ?? '-'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Verified • Approve'),
            ),
          ],
        ),
      );
      if (ok != true) return;
      await _service.reviewPayment(
        requestId: item['id'].toString(),
        approve: true,
      );
    } else {
      await _service.reviewPayment(
        requestId: item['id'].toString(),
        approve: false,
        reason: 'Payment could not be verified',
      );
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Admin'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : !_admin
              ? const Center(child: Text('Admin access required.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text(
                      'Direct UPI Settings',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            TextField(
                              controller: _upi,
                              autocorrect: false,
                              decoration: const InputDecoration(
                                labelText: 'Your UPI ID',
                                hintText: 'name@bank',
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _name,
                              decoration: const InputDecoration(
                                labelText: 'Payee Name',
                              ),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: _enabled,
                              onChanged: (value) {
                                setState(() => _enabled = value);
                              },
                              title: const Text('Enable Direct UPI Payments'),
                            ),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: _saving ? null : _save,
                                child: Text(_saving ? 'Saving…' : 'Save Settings'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Pending Approvals (${_pending.length})',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_pending.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'No payment is waiting for verification.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    else
                      ..._pending.map(
                        (item) => Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['plan_name']?.toString() ??
                                      item['plan_code'].toString(),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  item['user_email']?.toString() ??
                                      item['user_id'].toString(),
                                  style: const TextStyle(
                                    color: TenderColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text('Amount: ${_money(item['amount_paise'])}'),
                                Text('Order: ${item['order_ref']}'),
                                Row(
                                  children: [
                                    Expanded(child: Text('UTR: ${item['utr'] ?? '-'}')),
                                    IconButton(
                                      onPressed: item['utr'] == null
                                          ? null
                                          : () => Clipboard.setData(
                                                ClipboardData(
                                                  text: item['utr'].toString(),
                                                ),
                                              ),
                                      icon: const Icon(Icons.copy_outlined),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _review(item, false),
                                        child: const Text('Reject'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: FilledButton(
                                        onPressed: () => _review(item, true),
                                        child: const Text('Approve'),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}
