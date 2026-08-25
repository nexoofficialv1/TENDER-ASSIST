import 'package:flutter/material.dart';

import '../main.dart';
import '../theme.dart';

class LegalScreen extends StatefulWidget {
  const LegalScreen({super.key});

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> {
  bool _busy = false;

  Future<void> _requestDeletion() async {
    if (supabase.auth.currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in first to request account/data deletion.')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Request account/data deletion?'),
        content: const Text(
          'This creates a request to delete eligible synced Tender Assist account data. '
          'Local files saved on your phone are not removed automatically.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Submit Request'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _busy = true);
    try {
      await supabase.rpc(
        'request_account_deletion',
        params: {'p_reason': 'Requested from Tender Assist app'},
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Deletion request submitted. Processing is subject to security, '
            'accounting and legal retention requirements.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Deletion request failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy & Terms')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
        children: [
          const _Section(
            title: 'Privacy Policy',
            body:
                'Tender Assist processes account, company profile, document metadata, '
                'editable generated-document data, tender preferences and subscription '
                'status to provide its features. Location is accessed only after permission '
                'for location/radius tender search. Where local storage is supported, '
                'document files remain on the device while limited metadata may be synced. '
                'Tender Assist does not sell user data to advertisers.',
          ),
          const _Section(
            title: 'Tender & Government Disclaimer',
            body:
                'Tender Assist is an independent software product, not a Government '
                'department, tendering authority or official e-tender portal. Public '
                'official-source information may be cached or summarised. Users must verify '
                'the latest NIT, corrigendum, dates, fees, EMD, eligibility clauses and '
                'submission requirements on the official source.',
          ),
          const _Section(
            title: 'Eligibility & Generated Documents',
            body:
                'Eligibility results and AI-assisted explanations are decision-support '
                'tools and do not guarantee eligibility, acceptance or award. Generated '
                'invoices, bid letters, covering letters, declarations and self-certificates '
                'must be reviewed by the user. Tender Assist does not issue statutory or '
                'third-party certificates such as DSCs, bank solvency certificates, '
                'CA certificates, licences or EMD receipts.',
          ),
          const _Section(
            title: 'Subscription Terms',
            body:
                'Eligible new accounts receive a 14-day full free trial. Monthly: ₹999. '
                'Standard yearly: ₹9,999. Launch yearly offer: ₹8,999.10 (10% off). '
                'Direct UPI plans use manual renewal and do not automatically debit users.',
          ),
          const _Section(
            title: 'Direct UPI Verification',
            body:
                'Payment goes directly to the administrator-configured UPI ID. The user '
                'submits the UPI transaction reference/UTR. Subscription activates only '
                'after administrator verification. A UPI app success screen alone is not '
                'treated as final payment verification. Duplicate UTRs are not accepted.',
          ),
          const _Section(
            title: 'Cancellation, Renewal & Refunds',
            body:
                'Direct UPI plans do not auto-renew. Users can stop future renewal by not '
                'making the next payment. Paid access remains available until the approved '
                'period ends. Refund and payment-dispute requests are reviewed using the '
                'transaction facts, payment-network rules and applicable consumer law.',
          ),
          const _Section(
            title: 'Account & Data Deletion',
            body:
                'Signed-in users may submit a deletion request below. Eligible synced '
                'account data will be processed subject to security, fraud-prevention, '
                'accounting and legal retention requirements. Local files saved on the '
                'device must be removed by the device owner if desired.',
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _requestDeletion,
            icon: const Icon(Icons.delete_outline),
            label: Text(_busy ? 'Submitting…' : 'Request Account / Data Deletion'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: TenderColors.navy,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(color: TenderColors.muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}