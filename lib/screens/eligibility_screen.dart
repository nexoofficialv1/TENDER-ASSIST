import 'package:flutter/material.dart';

import '../main.dart';
import '../theme.dart';
import 'company_profile_screen.dart';

class EligibilityScreen extends StatefulWidget {
  const EligibilityScreen({super.key});

  @override
  State<EligibilityScreen> createState() => _EligibilityScreenState();
}

class _EligibilityScreenState extends State<EligibilityScreen> {
  bool _loading = true;
  bool _running = false;
  String? _companyId;
  String? _companyName;
  List<Map<String, dynamic>> _assessments = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final companies =
          await supabase.from('companies').select('id,legal_name').limit(1);
      if (companies.isEmpty) {
        _companyId = null;
        _companyName = null;
        _assessments = [];
        return;
      }
      _companyId = companies.first['id'] as String;
      _companyName = companies.first['legal_name']?.toString();

      final rows = await supabase
          .from('eligibility_assessments')
          .select(
            'id,tender_id,eligibility_status,match_score,document_readiness,'
            'technical_readiness,financial_readiness,missing_documents,'
            'blocking_reasons,assessed_at,tenders(title,department)',
          )
          .eq('company_id', _companyId!)
          .order('assessed_at', ascending: false);

      _assessments =
          rows.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Eligibility data load failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setupCompany() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CompanyProfileScreen()),
    );
    if (changed == true) await _load();
  }

  Future<void> _runActiveChecks() async {
    if (_companyId == null) {
      await _setupCompany();
      if (_companyId == null) return;
    }

    setState(() => _running = true);
    int checked = 0;
    int failed = 0;
    try {
      final tenders = await supabase
          .from('tenders')
          .select('id,title')
          .eq('status', 'active')
          .order('submission_deadline')
          .limit(20);

      if (tenders.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No active tender is available yet.')),
          );
        }
        return;
      }

      for (final tender in tenders) {
        try {
          await supabase.functions.invoke(
            'eligibility-check-v1',
            body: {
              'company_id': _companyId,
              'tender_id': tender['id'],
            },
          );
          checked++;
        } catch (_) {
          failed++;
        }
      }

      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Eligibility check complete: $checked checked'
              '${failed > 0 ? ', $failed need review' : ''}.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Color _color(String status) => switch (status) {
        'eligible' => const Color(0xFF188A62),
        'conditional' => TenderColors.orange,
        'missing_documents' => TenderColors.orange,
        'not_eligible' => const Color(0xFFBF3B3B),
        _ => TenderColors.blue,
      };

  String _label(String status) => switch (status) {
        'eligible' => 'Eligible',
        'conditional' => 'Conditional',
        'missing_documents' => 'Documents Missing',
        'not_eligible' => 'Not Eligible',
        'needs_clarification' => 'Needs Clarification',
        _ => status,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Eligibility Matching')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              _companyName ?? 'Can I Apply?',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tender requirement বনাম verified company data মিলিয়ে hard eligibility gate ও readiness score দেখাবে.',
              style: TextStyle(color: TenderColors.muted, height: 1.4),
            ),
            const SizedBox(height: 16),
            if (_companyId == null)
              Card(
                child: ListTile(
                  leading:
                      const Icon(Icons.business_outlined, color: TenderColors.blue),
                  title: const Text(
                    'Company Profile required',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: const Text('Create profile before eligibility matching.'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _setupCompany,
                ),
              )
            else
              FilledButton.icon(
                onPressed: _running ? null : _runActiveChecks,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  _running ? 'Checking active tenders…' : 'Check Active Tenders',
                ),
              ),
            const SizedBox(height: 18),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_companyId != null && _assessments.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No eligibility result yet. Open a tender and tap “Check Eligibility”, or run checks above.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ..._assessments.map((a) {
                final status = a['eligibility_status']?.toString() ?? 'review';
                final tender = a['tenders'];
                final title = tender is Map
                    ? (tender['title'] ?? 'Tender').toString()
                    : 'Tender';
                final score = a['match_score'] ?? 0;
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: _color(status).withValues(alpha: .12),
                      foregroundColor: _color(status),
                      child: const Icon(Icons.verified_outlined),
                    ),
                    title: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text('Match score: $score%'),
                    trailing: Text(
                      _label(status),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: _color(status),
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
