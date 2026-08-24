import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../main.dart';
import '../models/tender.dart';
import '../theme.dart';
import 'tender_detail_screen.dart';

class EligibilityDetailScreen extends StatefulWidget {
  const EligibilityDetailScreen({
    super.key,
    required this.assessmentId,
    required this.tenderId,
  });

  final String assessmentId;
  final String tenderId;

  @override
  State<EligibilityDetailScreen> createState() =>
      _EligibilityDetailScreenState();
}

class _EligibilityDetailScreenState extends State<EligibilityDetailScreen> {
  bool _loading = true;
  Map<String, dynamic>? _assessment;
  Map<String, dynamic>? _tender;
  List<Map<String, dynamic>> _results = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final values = await Future.wait([
        supabase
            .from('eligibility_assessments')
            .select(
              'id,tender_id,eligibility_status,match_score,document_readiness,'
              'technical_readiness,financial_readiness,blocking_reasons,'
              'missing_documents,explanation,assessed_at,engine_version',
            )
            .eq('id', widget.assessmentId)
            .single(),
        supabase
            .from('tenders')
            .select(
              'id,title,organisation,department,category,description,location_text,'
              'district,estimated_value,emd_amount,tender_fee,published_at,'
              'submission_deadline,opening_at,official_url,status,raw_metadata',
            )
            .eq('id', widget.tenderId)
            .single(),
        supabase
            .from('eligibility_requirement_results')
            .select(
              'id,result,observed_value,reason,supporting_document_ids,'
              'tender_requirements(title,requirement_type,mandatory,'
              'required_number,required_text,unit)',
            )
            .eq('assessment_id', widget.assessmentId)
            .order('created_at'),
      ]);

      _assessment = Map<String, dynamic>.from(values[0] as Map);
      _tender = Map<String, dynamic>.from(values[1] as Map);
      _results = (values[2] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _number(dynamic value) =>
      (num.tryParse('${value ?? 0}') ?? 0).toDouble();

  String _date(dynamic value) {
    if (value == null) return 'Not available';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    return DateFormat('dd MMM yyyy, hh:mm a').format(parsed.toLocal());
  }

  String _status(String status) => switch (status) {
        'eligible' => 'Eligible',
        'likely_eligible' => 'Likely Eligible',
        'conditional' => 'Conditionally Eligible',
        'missing_documents' => 'Documents Missing',
        'not_eligible' => 'Not Eligible',
        'needs_clarification' => 'Needs Clarification',
        _ => status,
      };

  Color _statusColor(String status) => switch (status) {
        'eligible' || 'likely_eligible' => const Color(0xFF188A62),
        'conditional' || 'missing_documents' => TenderColors.orange,
        'not_eligible' => const Color(0xFFBF3B3B),
        _ => TenderColors.blue,
      };

  Color _resultColor(String result) => switch (result) {
        'pass' => const Color(0xFF188A62),
        'fail' => const Color(0xFFBF3B3B),
        'missing' || 'review' => TenderColors.orange,
        _ => TenderColors.muted,
      };

  List<Map<String, dynamic>> _jsonList(dynamic value) {
    if (value is! List) return [];
    return value
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Widget _readiness(String label, dynamic raw) {
    final value = _number(raw).clamp(0, 100);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${value.toStringAsFixed(0)}%',
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: value / 100,
            minHeight: 7,
            borderRadius: BorderRadius.circular(99),
          ),
        ],
      ),
    );
  }

  Future<void> _openTender() async {
    if (_tender == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => TenderDetailScreen(
          tender: Tender.fromMap(_tender!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_assessment == null || _tender == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Eligibility Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error ?? 'Details unavailable.'),
          ),
        ),
      );
    }

    final a = _assessment!;
    final t = _tender!;
    final status = a['eligibility_status']?.toString() ?? 'needs_clarification';
    final explanation = a['explanation'] is Map
        ? Map<String, dynamic>.from(a['explanation'] as Map)
        : <String, dynamic>{};
    final requirementsAvailable =
        explanation['requirements_available'] != false &&
        (explanation['total'] ?? 0) != 0;

    final blocking = _jsonList(a['blocking_reasons']);
    final missing = _jsonList(a['missing_documents']);

    return Scaffold(
      appBar: AppBar(title: const Text('Eligibility Details')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            Text(
              t['title']?.toString() ?? 'Tender',
              style: const TextStyle(
                fontSize: 23,
                height: 1.2,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t['department']?.toString() ??
                  t['organisation']?.toString() ??
                  'Department not stated',
              style: const TextStyle(
                color: TenderColors.blue,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _statusColor(status).withValues(alpha: .08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _statusColor(status).withValues(alpha: .25),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    status == 'eligible'
                        ? Icons.verified
                        : status == 'not_eligible'
                            ? Icons.cancel_outlined
                            : Icons.fact_check_outlined,
                    color: _statusColor(status),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _status(status),
                          style: TextStyle(
                            color: _statusColor(status),
                            fontWeight: FontWeight.w900,
                            fontSize: 19,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          requirementsAvailable
                              ? 'Match score: ${_number(a['match_score']).toStringAsFixed(1)}%'
                              : 'Match score: Not assessed',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (!requirementsAvailable) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E8),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Text(
                  'এই tender-এর NIT/eligibility clauses এখনও extract হয়নি। '
                  'তাই এখন final Eligible/Not Eligible বলা হবে না। '
                  'Requirement data পাওয়া গেলে আবার score calculate হবে.',
                  style: TextStyle(height: 1.4),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _readiness('Document Readiness', a['document_readiness']),
                    _readiness('Technical Readiness', a['technical_readiness']),
                    _readiness('Financial Readiness', a['financial_readiness']),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _Info(label: 'Location', value: t['location_text']?.toString() ?? 'Not stated'),
                    _Info(label: 'Category', value: t['category']?.toString() ?? 'Not classified'),
                    _Info(label: 'Bid Closing', value: _date(t['submission_deadline'])),
                    _Info(label: 'Bid Opening', value: _date(t['opening_at'])),
                    _Info(label: 'Assessed At', value: _date(a['assessed_at'])),
                  ],
                ),
              ),
            ),
            if (blocking.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ReasonBox(
                title: 'Blocking Reasons',
                color: const Color(0xFFBF3B3B),
                items: blocking,
              ),
            ],
            if (missing.isNotEmpty) ...[
              const SizedBox(height: 12),
              _ReasonBox(
                title: 'Missing Documents / Data',
                color: TenderColors.orange,
                items: missing,
              ),
            ],
            const SizedBox(height: 18),
            const Text(
              'Requirement-by-Requirement',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            if (_results.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'Tender-specific requirements have not been extracted yet.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ..._results.map((row) {
                final req = row['tender_requirements'] is Map
                    ? Map<String, dynamic>.from(
                        row['tender_requirements'] as Map,
                      )
                    : <String, dynamic>{};
                final result = row['result']?.toString() ?? 'review';
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          _resultColor(result).withValues(alpha: .12),
                      foregroundColor: _resultColor(result),
                      child: Icon(
                        result == 'pass'
                            ? Icons.check
                            : result == 'fail'
                                ? Icons.close
                                : Icons.priority_high,
                      ),
                    ),
                    title: Text(
                      req['title']?.toString() ?? 'Requirement',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    subtitle: Text(row['reason']?.toString() ?? ''),
                    trailing: Text(
                      result.toUpperCase(),
                      style: TextStyle(
                        color: _resultColor(result),
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                      ),
                    ),
                  ),
                );
              }),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _openTender,
              icon: const Icon(Icons.description_outlined),
              label: Text(
                status == 'eligible'
                    ? 'View Full Tender & Prepare Bid'
                    : 'View Full Tender Details',
              ),
            ),
          ],
        ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              label,
              style: const TextStyle(
                color: TenderColors.muted,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReasonBox extends StatelessWidget {
  const _ReasonBox({
    required this.title,
    required this.color,
    required this.items,
  });

  final String title;
  final Color color;
  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 8),
            ...items.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Text(
                  '• ${e['title'] ?? 'Requirement'} — ${e['reason'] ?? 'Needs attention'}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
