import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../models/tender.dart';
import '../theme.dart';
import 'company_profile_screen.dart';
import 'my_bids_screen.dart';

class TenderDetailScreen extends StatefulWidget {
  const TenderDetailScreen({super.key, required this.tender});

  final Tender tender;

  @override
  State<TenderDetailScreen> createState() => _TenderDetailScreenState();
}

class _TenderDetailScreenState extends State<TenderDetailScreen> {
  bool _checking = false;

  Tender get tender => widget.tender;

  String _statusLabel(String s) => switch (s) {
        'eligible' => 'Eligible ✅',
        'conditional' => 'Conditionally Eligible ⚠️',
        'missing_documents' => 'Documents Missing ⚠️',
        'not_eligible' => 'Not Eligible ❌',
        'needs_clarification' => 'Needs Clarification',
        _ => s,
      };

  Future<Map<String, dynamic>?> _myCompany() async {
    final rows =
        await supabase.from('companies').select('id,legal_name').limit(1);
    if (rows.isEmpty) return null;
    return Map<String, dynamic>.from(rows.first);
  }


  Future<void> _openExactOfficialTender() async {
    try {
      final row = await supabase
          .from('tenders')
          .select('raw_metadata,official_url,organisation,department')
          .eq('id', tender.id)
          .single();

      final rawMetadata = row['raw_metadata'] is Map
          ? Map<String, dynamic>.from(row['raw_metadata'] as Map)
          : <String, dynamic>{};

      final referenceNo = rawMetadata['reference_no']?.toString();
      final fallbackUrl =
          row['official_url']?.toString() ?? tender.officialUrl;

      final response = await supabase.functions.invoke(
        'resolve-official-tender-v1',
        body: {
          'reference_no': referenceNo,
          'title': tender.title,
          'official_url': fallbackUrl,
          'organisation':
              row['organisation']?.toString() ??
              row['department']?.toString() ??
              tender.organisation ??
              tender.department,
        },
      );

      final data = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{};

      final directUrl = data['direct_url']?.toString();

      if (data['resolved'] == true &&
          directUrl != null &&
          directUrl.isNotEmpty) {
        final uri = Uri.tryParse(directUrl);
        if (uri != null) {
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          return;
        }
      }

      if (referenceNo != null && referenceNo.isNotEmpty) {
        await Clipboard.setData(ClipboardData(text: referenceNo));
      }

      final fallback =
          data['fallback_url']?.toString() ?? fallbackUrl;

      if (fallback != null && fallback.isNotEmpty) {
        final uri = Uri.tryParse(fallback);
        if (uri != null) {
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        }
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          content: Text(
            referenceNo == null || referenceNo.isEmpty
                ? 'Exact official tender link is not available right now.'
                : 'Fresh exact link was unavailable. Tender Reference No. copied for official portal search.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open exact official tender: $e'),
        ),
      );
    }
  }

  Future<void> _checkEligibility() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in first.')),
      );
      return;
    }

    var company = await _myCompany();
    if (!mounted) return;

    if (company == null) {
      final created = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const CompanyProfileScreen()),
      );
      if (!mounted || created != true) return;

      company = await _myCompany();
      if (!mounted || company == null) return;
    }

    setState(() => _checking = true);
    try {
      final response = await supabase.functions.invoke(
        'eligibility-check-v1',
        body: {
          'company_id': company['id'],
          'tender_id': tender.id,
        },
      );

      final raw = response.data;
      if (raw is! Map) {
        throw Exception('Unexpected eligibility response');
      }
      final data = Map<String, dynamic>.from(raw);
      if (data['error'] != null) throw Exception(data['error']);

      final assessment =
          Map<String, dynamic>.from(data['assessment'] as Map);
      final status = assessment['eligibility_status']?.toString() ?? 'review';
      final score = assessment['match_score'] ?? 0;
      final missing = data['missing_documents'];
      final missingCount = missing is List ? missing.length : 0;
      final canPrepare = status != 'not_eligible';

      if (!mounted) return;
      final prepare = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_statusLabel(status)),
          content: Text(
            'Match score: $score%\n'
            'Missing mandatory documents: $missingCount\n\n'
            '${status == 'not_eligible' ? 'Mandatory eligibility gate failed.' : 'You can continue to Bid Preparation and resolve pending items there.'}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Close'),
            ),
            if (canPrepare)
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Prepare My Bid'),
              ),
          ],
        ),
      );

      if (prepare == true) {
        await _prepareBid(company['id'].toString());
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Eligibility check failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _prepareBid(String companyId) async {
    final user = supabase.auth.currentUser!;
    try {
      final workspace = await supabase
          .from('bid_workspaces')
          .upsert(
            {
              'company_id': companyId,
              'tender_id': tender.id,
              'created_by': user.id,
              'status': 'preparing',
            },
            onConflict: 'company_id,tender_id',
          )
          .select('id')
          .single();

      final workspaceId = workspace['id'].toString();
      final existing = await supabase
          .from('bid_steps')
          .select('id')
          .eq('workspace_id', workspaceId)
          .limit(1);

      if (existing.isEmpty) {
        const definitions = <(String, String)>[
          ('Profile verification', 'Confirm company identity and profile data.'),
          ('Eligibility check', 'Review hard eligibility gates and conditions.'),
          ('Mandatory certificates', 'Attach required statutory certificates.'),
          ('Tender declarations', 'Prepare declarations, undertakings and affidavits.'),
          ('Technical bid documents', 'Assemble technical compliance documents.'),
          ('Credential documents', 'Attach work orders and completion credentials.'),
          ('Financial documents', 'Attach ITR, balance sheet, turnover and solvency documents.'),
          ('EMD / Bid Security', 'Prepare EMD, exemption proof or bid security as applicable.'),
          ('BOQ verification', 'Review quantities, rates and financial bid file.'),
          ('Final document audit', 'Check file names, pages, signatures and mandatory attachments.'),
          ('DSC / Signing check', 'Verify valid DSC and signing authority.'),
          ('Official Portal Submission', 'Submit on the official e-tender portal and save acknowledgement.'),
        ];

        await supabase.from('bid_steps').insert([
          for (var i = 0; i < definitions.length; i++)
            {
              'workspace_id': workspaceId,
              'sequence_no': i + 1,
              'step_code': 'STEP_${(i + 1).toString().padLeft(2, '0')}',
              'title': definitions[i].$1,
              'instructions': definitions[i].$2,
              'status': i < 2 ? 'done' : 'pending',
            },
        ]);
      }

      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BidSequenceScreen(
            workspaceId: workspaceId,
            title: tender.title,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create bid workspace: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tender Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tender.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            tender.department ?? tender.organisation ?? 'Department not stated',
            style: const TextStyle(
              color: TenderColors.blue,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 24,
                runSpacing: 16,
                children: [
                  _Info(
                    label: 'Location',
                    value: tender.locationText ?? tender.district ?? 'Not stated',
                  ),
                  _Info(
                    label: 'Category',
                    value: tender.category ?? 'Not stated',
                  ),
                  _Info(
                    label: 'Closing',
                    value: tender.submissionDeadline == null
                        ? 'Not stated'
                        : DateFormat('dd MMM yyyy, hh:mm a')
                            .format(tender.submissionDeadline!.toLocal()),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: _checking ? null : _checkEligibility,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFEFFBFA),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFCDEEEB)),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Can I Apply?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: TenderColors.navy,
                          ),
                        ),
                        SizedBox(height: 7),
                        Text(
                          'Tap here to compare this tender with your company profile, verified documents and credentials.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _checking
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _openExactOfficialTender,
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open Exact Official Tender'),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: TenderColors.muted),
          ),
          const SizedBox(height: 3),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
