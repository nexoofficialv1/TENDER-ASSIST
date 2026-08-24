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
  const TenderDetailScreen({
    super.key,
    required this.tender,
  });

  final Tender tender;

  @override
  State<TenderDetailScreen> createState() => _TenderDetailScreenState();
}

class _TenderDetailScreenState extends State<TenderDetailScreen> {
  bool _loading = true;
  bool _checking = false;

  Map<String, dynamic>? _row;
  Map<String, dynamic> _detail = {};
  List<Map<String, dynamic>> _documents = [];

  Tender get tender => widget.tender;

  @override
  void initState() {
    super.initState();
    _loadFullDetails();
  }

  Future<void> _loadFullDetails() async {
    if (mounted) setState(() => _loading = true);

    try {
      final row = await supabase
          .from('tenders')
          .select(
            'id,title,organisation,department,category,description,'
            'location_text,district,subdivision,block_name,pincode,'
            'estimated_value,emd_amount,tender_fee,published_at,'
            'submission_deadline,opening_at,official_url,document_url,'
            'status,raw_metadata,updated_at',
          )
          .eq('id', tender.id)
          .single();

      final map = Map<String, dynamic>.from(row);
      final raw = map['raw_metadata'] is Map
          ? Map<String, dynamic>.from(map['raw_metadata'] as Map)
          : <String, dynamic>{};

      final detail = raw['detail'] is Map
          ? Map<String, dynamic>.from(raw['detail'] as Map)
          : <String, dynamic>{};

      final docsRaw = detail['documents'];
      final docs = docsRaw is List
          ? docsRaw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : <Map<String, dynamic>>[];

      final stableDocumentUrl = map['document_url']?.toString();
      if (docs.isEmpty &&
          stableDocumentUrl != null &&
          stableDocumentUrl.isNotEmpty) {
        docs.add({
          'type': 'Tender Notice',
          'name': 'Tender Notice / NIT',
          'url': stableDocumentUrl,
        });
      }

      if (!mounted) return;
      setState(() {
        _row = map;
        _detail = detail;
        _documents = docs;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tender details load failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _text(dynamic value) {
    final s = value?.toString().trim();
    if (s == null ||
        s.isEmpty ||
        s.toLowerCase() == 'null' ||
        s.toUpperCase() == 'NA') {
      return null;
    }
    return s;
  }

  double? _number(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().replaceAll(',', ''));
  }

  DateTime? _dateValue(dynamic value) {
    if (value == null) return null;

    final direct = DateTime.tryParse(value.toString());
    if (direct != null) return direct;

    for (final pattern in [
      'dd-MMM-yyyy hh:mm a',
      'dd/MM/yyyy',
    ]) {
      try {
        return DateFormat(pattern).parse(value.toString());
      } catch (_) {}
    }
    return null;
  }

  String _date(dynamic value) {
    final parsed = _dateValue(value);
    if (parsed == null) return _text(value) ?? 'Not available';

    return DateFormat(
      'dd MMM yyyy, hh:mm a',
    ).format(parsed.toLocal());
  }

  String _money(dynamic value) {
    final n = _number(value);
    if (n == null) return 'Not available';

    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(n);
  }

  String _statusLabel(String status) => switch (status) {
        'eligible' => 'Eligible ✅',
        'likely_eligible' => 'Likely Eligible ✅',
        'conditional' => 'Conditionally Eligible ⚠️',
        'missing_documents' => 'Documents Missing ⚠️',
        'not_eligible' => 'Not Eligible ❌',
        'needs_clarification' => 'Needs Clarification',
        _ => status,
      };

  Future<void> _openUrl(String? raw) async {
    final text = _text(raw);
    if (text == null) return;

    final uri = Uri.tryParse(text);
    if (uri == null) return;

    final opened = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open this tender document.'),
        ),
      );
    }
  }

  Future<void> _copyReference() async {
    final raw = _row?['raw_metadata'];
    final metadata = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};

    final reference = _text(
      _detail['tender_reference_number'] ??
          metadata['reference_no'],
    );

    if (reference == null) return;

    await Clipboard.setData(ClipboardData(text: reference));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied: $reference')),
    );
  }

  Future<Map<String, dynamic>?> _myCompany() async {
    final rows =
        await supabase.from('companies').select('id,legal_name').limit(1);

    if (rows.isEmpty) return null;
    return Map<String, dynamic>.from(rows.first);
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
        MaterialPageRoute(
          builder: (_) => const CompanyProfileScreen(),
        ),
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

      final status =
          assessment['eligibility_status']?.toString() ??
          'needs_clarification';

      final explanation = assessment['explanation'] is Map
          ? Map<String, dynamic>.from(
              assessment['explanation'] as Map,
            )
          : <String, dynamic>{};

      final requirementsAvailable =
          explanation['requirements_available'] != false &&
          (explanation['total'] ?? 0) != 0;

      final score = assessment['match_score'] ?? 0;
      final missing = data['missing_documents'];
      final missingCount = missing is List ? missing.length : 0;

      final canPrepare = status != 'not_eligible' &&
          status != 'needs_clarification';

      if (!mounted) return;

      final prepare = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(_statusLabel(status)),
          content: Text(
            requirementsAvailable
                ? 'Match score: $score%\n'
                    'Missing mandatory documents: $missingCount'
                : 'Tender-specific eligibility clauses have not been '
                    'fully extracted yet. Final eligibility is not assessed.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Close'),
            ),
            if (canPrepare)
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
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
    final user = supabase.auth.currentUser;
    if (user == null) return;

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
          ('Final document audit', 'Check file names, pages, signatures and attachments.'),
          ('DSC / Signing check', 'Verify valid DSC and signing authority.'),
          ('Official Portal Submission', 'Submit on official portal and save acknowledgement.'),
        ];

        await supabase.from('bid_steps').insert([
          for (var i = 0; i < definitions.length; i++)
            {
              'workspace_id': workspaceId,
              'sequence_no': i + 1,
              'step_code':
                  'STEP_${(i + 1).toString().padLeft(2, '0')}',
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

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 9),
      child: Row(
        children: [
          Icon(icon, color: TenderColors.blue, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(List<Widget> children) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(children: children),
      ),
    );
  }

  Widget _line(String label, String? value) {
    if (value == null || value.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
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
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final row = _row;

    final raw = row?['raw_metadata'] is Map
        ? Map<String, dynamic>.from(
            row!['raw_metadata'] as Map,
          )
        : <String, dynamic>{};

    final reference = _text(
      _detail['tender_reference_number'] ??
          raw['reference_no'],
    );

    final workDescription = _text(
      _detail['work_description'] ??
          row?['description'],
    );

    final enriched = raw['enrichment_status'] == 'enriched' ||
        _detail['ok'] == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tender Details'),
        actions: [
          IconButton(
            onPressed: _loadFullDetails,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh backend details',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadFullDetails,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            Text(
              row?['title']?.toString() ?? tender.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                height: 1.17,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              row?['organisation']?.toString() ??
                  tender.organisation ??
                  row?['department']?.toString() ??
                  tender.department ??
                  'Department not stated',
              style: const TextStyle(
                color: TenderColors.blue,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: Icon(
                    enriched
                        ? Icons.cloud_done_outlined
                        : Icons.sync_outlined,
                    size: 17,
                  ),
                  label: Text(
                    enriched
                        ? 'Backend Full Details'
                        : 'Basic Tender Data',
                  ),
                ),
                if (row?['district'] != null)
                  Chip(label: Text(row!['district'].toString())),
              ],
            ),
            if (_loading) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(minHeight: 3),
            ],
            if (workDescription != null) ...[
              _sectionTitle(
                'Work Description',
                Icons.description_outlined,
              ),
              _infoCard([
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    workDescription,
                    style: const TextStyle(height: 1.45),
                  ),
                ),
              ]),
            ],
            _sectionTitle('Tender Overview', Icons.info_outline),
            _infoCard([
              _line('Reference No.', reference),
              _line('Tender ID', _text(_detail['tender_id'])),
              _line(
                'Organisation',
                _text(_detail['organisation_chain']) ??
                    _text(row?['organisation']),
              ),
              _line('Tender Type', _text(_detail['tender_type'])),
              _line(
                'Category',
                _text(_detail['tender_category']) ??
                    _text(row?['category']),
              ),
              _line('Product Category', _text(_detail['product_category'])),
              _line('Form of Contract', _text(_detail['form_of_contract'])),
              _line('Contract Type', _text(_detail['contract_type'])),
              _line('No. of Covers', _text(_detail['no_of_covers'])),
              _line('Payment Mode', _text(_detail['payment_mode'])),
            ]),
            _sectionTitle('Financial & EMD', Icons.currency_rupee),
            _infoCard([
              _line('Tender Value', _money(row?['estimated_value'])),
              _line('EMD', _money(row?['emd_amount'])),
              _line('Tender Fee', _money(row?['tender_fee'])),
              _line(
                'EMD Exemption',
                _text(_detail['emd_exemption_allowed']),
              ),
              _line('EMD Type', _text(_detail['emd_fee_type'])),
              _line('EMD Percentage', _text(_detail['emd_percentage'])),
            ]),
            _sectionTitle(
              'Location & Execution',
              Icons.location_on_outlined,
            ),
            _infoCard([
              _line(
                'Location',
                _text(row?['location_text']) ?? tender.locationText,
              ),
              _line('District', _text(row?['district']) ?? tender.district),
              _line('Subdivision', _text(row?['subdivision'])),
              _line('Block', _text(row?['block_name'])),
              _line('Pincode', _text(row?['pincode'])),
              _line(
                'Bid Validity',
                _detail['bid_validity_days'] == null
                    ? null
                    : '${_detail['bid_validity_days']} days',
              ),
              _line(
                'Work Period',
                _detail['period_of_work_days'] == null
                    ? null
                    : '${_detail['period_of_work_days']} days',
              ),
              _line('Bid Opening Place', _text(_detail['bid_opening_place'])),
            ]),
            _sectionTitle(
              'Critical Dates',
              Icons.calendar_month_outlined,
            ),
            _infoCard([
              _line(
                'Published',
                _date(
                  row?['published_at'] ??
                      _detail['published_date'],
                ),
              ),
              _line(
                'Download Start',
                _text(_detail['document_download_start']),
              ),
              _line(
                'Download End',
                _text(_detail['document_download_end']),
              ),
              _line('Bid Start', _text(_detail['bid_submission_start'])),
              _line(
                'Bid Closing',
                _date(
                  row?['submission_deadline'] ??
                      tender.submissionDeadline,
                ),
              ),
              _line('Bid Opening', _date(row?['opening_at'])),
            ]),
            if (_text(_detail['inviting_authority_name']) != null ||
                _text(_detail['inviting_authority_address']) != null) ...[
              _sectionTitle(
                'Tender Inviting Authority',
                Icons.account_balance_outlined,
              ),
              _infoCard([
                _line(
                  'Authority',
                  _text(_detail['inviting_authority_name']),
                ),
                _line(
                  'Address',
                  _text(_detail['inviting_authority_address']),
                ),
              ]),
            ],
            _sectionTitle(
              'Tender Documents',
              Icons.folder_copy_outlined,
            ),
            if (_documents.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No tender document link is cached yet.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ..._documents.map(
                (doc) => Card(
                  child: ListTile(
                    onTap: _text(doc['url']) == null
                        ? null
                        : () => _openUrl(doc['url']?.toString()),
                    leading: const Icon(
                      Icons.description_outlined,
                      color: TenderColors.blue,
                    ),
                    title: Text(
                      _text(doc['name']) ?? 'Tender Document',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    subtitle: Text(
                      [
                        _text(doc['type']),
                        _text(doc['description']),
                        if (_number(doc['size_kb']) != null)
                          '${_number(doc['size_kb'])!.toStringAsFixed(0)} KB',
                      ].whereType<String>().join(' • '),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: _text(doc['url']) == null
                        ? null
                        : const Icon(Icons.open_in_new),
                  ),
                ),
              ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _checking ? null : _checkEligibility,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFFBFA),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: const Color(0xFFCDEEEB),
                  ),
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
                            'Compare this tender with your company profile, '
                            'documents and credentials.',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _checking
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (reference != null)
              OutlinedButton.icon(
                onPressed: _copyReference,
                icon: const Icon(Icons.copy_outlined),
                label: const Text('Copy Tender Reference No.'),
              ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => _openUrl(
                row?['official_url']?.toString() ??
                    tender.officialUrl,
              ),
              icon: const Icon(Icons.open_in_new),
              label: const Text(
                'Official Source / Submission Portal',
              ),
            ),
          ],
        ),
      ),
    );
  }
}