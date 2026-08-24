import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../services/bid_pdf_service.dart';
import '../theme.dart';

class BidDocumentCenterScreen extends StatefulWidget {
  const BidDocumentCenterScreen({
    super.key,
    required this.workspaceId,
    required this.title,
  });

  final String workspaceId;
  final String title;

  @override
  State<BidDocumentCenterScreen> createState() =>
      _BidDocumentCenterScreenState();
}

class _BidDocumentCenterScreenState
    extends State<BidDocumentCenterScreen> {
  final _pdfService = BidPdfService();

  bool _loading = true;
  bool _generating = false;

  Map<String, dynamic>? _workspace;
  Map<String, dynamic>? _company;
  Map<String, dynamic>? _tender;
  List<Map<String, dynamic>> _documents = [];

  static const _templates = <String, String>{
    'Covering Letter':
        'To,\nThe Tender Inviting Authority\n\nSubject: Submission of bid.\n\n'
        'We hereby submit our bid for the above tender and confirm that the '
        'information and documents submitted by us are true and complete.',
    'Bid Submission Letter':
        'We submit our technical and financial bid in accordance with the '
        'conditions of the tender. We agree to remain bound by our bid during '
        'the prescribed validity period.',
    'Declaration':
        'We declare that all information furnished in the bid is true and '
        'correct and that no material information has been concealed.',
    'Undertaking':
        'We undertake to comply with all tender conditions, statutory '
        'requirements and instructions of the Tender Inviting Authority.',
    'Non-Blacklisting Declaration':
        'We declare that our firm is not blacklisted or debarred by any '
        'Government Department / PSU, except where specifically disclosed.',
    'Authorization Letter':
        'This is to authorize the designated signatory to sign and submit '
        'documents connected with this tender on behalf of the firm.',
    'Experience Statement':
        'Details of relevant work experience and credentials are submitted '
        'with supporting work orders and completion certificates.',
    'Turnover Statement':
        'Financial turnover details for the relevant years are submitted '
        'with supporting financial statements / CA certificates.',
    'Technical Compliance Sheet':
        'We confirm compliance with the technical requirements of the tender '
        'subject to the detailed schedules and supporting documents enclosed.',
    'Document Index':
        'Index of documents submitted with the technical and financial bid.',
    'Bid Checklist':
        'Final checklist for profile, certificates, declarations, technical '
        'documents, financial documents, EMD, BOQ and DSC.',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);

    try {
      final workspace = await supabase
          .from('bid_workspaces')
          .select(
            'id,company_id,tender_id,status,overall_progress,'
            'official_submission_reference',
          )
          .eq('id', widget.workspaceId)
          .single();

      final companyId = workspace['company_id'].toString();
      final tenderId = workspace['tender_id'].toString();

      final result = await Future.wait([
        supabase
            .from('companies')
            .select(
              'id,legal_name,trade_name,pan,gstin,phone,email,address,branding',
            )
            .eq('id', companyId)
            .single(),
        supabase
            .from('tenders')
            .select(
              'id,title,department,organisation,location_text,'
              'submission_deadline,opening_at,raw_metadata',
            )
            .eq('id', tenderId)
            .single(),
        supabase
            .from('generated_documents')
            .select(
              'id,document_type,title,generation_status,content_json,'
              'storage_path,created_at,updated_at',
            )
            .eq('workspace_id', widget.workspaceId)
            .order('created_at'),
      ]);

      _workspace = Map<String, dynamic>.from(workspace);
      _company = Map<String, dynamic>.from(result[0] as Map);
      _tender = Map<String, dynamic>.from(result[1] as Map);
      _documents = (result[2] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _generatePack() async {
    if (_company == null || _tender == null || _workspace == null) return;

    setState(() => _generating = true);

    try {
      for (final entry in _templates.entries) {
        final body =
            '${entry.value}\n\nTender: ${_tender!['title']}\n'
            'Department: ${_tender!['department'] ?? _tender!['organisation'] ?? ''}';

        final local = await _pdfService.generate(
          company: _company!,
          tender: _tender!,
          documentTitle: entry.key,
          body: body,
        );

        final existing = _documents
            .where((e) => e['title']?.toString() == entry.key)
            .toList();

        final content = {
          'body': body,
          ...local,
          'branding_mode': 'company_letterhead_or_logo',
        };

        if (existing.isEmpty) {
          await supabase.from('generated_documents').insert({
            'workspace_id': widget.workspaceId,
            'company_id': _workspace!['company_id'],
            'tender_id': _workspace!['tender_id'],
            'document_type': entry.key
                .toLowerCase()
                .replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
            'title': entry.key,
            'generation_status': 'generated',
            'content_json': content,
            'generated_by_model': 'local_template_engine_v1',
          });
        } else {
          await supabase
              .from('generated_documents')
              .update({
                'generation_status': 'generated',
                'content_json': content,
                'generated_by_model': 'local_template_engine_v1',
              })
              .eq('id', existing.first['id']);
        }
      }

      await _load();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Bid Pack generated on company letterhead and saved to phone.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bid pack generation failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  Uri? _localUri(Map<String, dynamic> doc) {
    final content = doc['content_json'] is Map
        ? Map<String, dynamic>.from(doc['content_json'] as Map)
        : <String, dynamic>{};

    final raw =
        content['local_uri']?.toString() ?? content['local_path']?.toString();

    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith('content://') || raw.startsWith('file://')) {
      return Uri.tryParse(raw);
    }
    return Uri.file(raw);
  }

  Future<void> _view(Map<String, dynamic> doc) async {
    final uri = _localUri(doc);

    if (uri == null) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BidDocumentEditScreen(
            document: doc,
            company: _company!,
            tender: _tender!,
            workspaceId: widget.workspaceId,
          ),
        ),
      );
      await _load();
      return;
    }

    final ok = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No compatible PDF viewer found.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bid Documents')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'All generated documents use the company letterhead if selected. '
              'Otherwise logo + company profile header is used.',
              style: TextStyle(
                color: TenderColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),

            FilledButton.icon(
              onPressed: _generating || _loading ? null : _generatePack,
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                _generating
                    ? 'Generating Bid Pack…'
                    : 'Generate / Refresh Bid Pack',
              ),
            ),
            const SizedBox(height: 16),

            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_documents.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text(
                    'No bid documents yet. Generate the Bid Pack.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ..._documents.map(
                (doc) => Card(
                  child: ListTile(
                    onTap: () => _view(doc),
                    leading: const Icon(
                      Icons.picture_as_pdf_outlined,
                      color: TenderColors.blue,
                    ),
                    title: Text(
                      doc['title']?.toString() ?? 'Bid Document',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    subtitle: Text(
                      '${doc['generation_status'] ?? 'draft'} • '
                      'Tap to view',
                    ),
                    trailing: IconButton(
                      tooltip: 'Edit data',
                      onPressed: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BidDocumentEditScreen(
                              document: doc,
                              company: _company!,
                              tender: _tender!,
                              workspaceId: widget.workspaceId,
                            ),
                          ),
                        );
                        await _load();
                      },
                      icon: const Icon(Icons.edit_note_outlined),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BidDocumentEditScreen extends StatefulWidget {
  const BidDocumentEditScreen({
    super.key,
    required this.document,
    required this.company,
    required this.tender,
    required this.workspaceId,
  });

  final Map<String, dynamic> document;
  final Map<String, dynamic> company;
  final Map<String, dynamic> tender;
  final String workspaceId;

  @override
  State<BidDocumentEditScreen> createState() =>
      _BidDocumentEditScreenState();
}

class _BidDocumentEditScreenState extends State<BidDocumentEditScreen> {
  final _body = TextEditingController();
  final _service = BidPdfService();
  bool _saving = false;

  @override
  void initState() {
    super.initState();

    final content = widget.document['content_json'] is Map
        ? Map<String, dynamic>.from(
            widget.document['content_json'] as Map,
          )
        : <String, dynamic>{};

    _body.text = (content['body'] ?? '').toString();
  }

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _saveAndRegenerate() async {
    setState(() => _saving = true);

    try {
      final local = await _service.generate(
        company: widget.company,
        tender: widget.tender,
        documentTitle:
            widget.document['title']?.toString() ?? 'Bid Document',
        body: _body.text,
      );

      final existing = widget.document['content_json'] is Map
          ? Map<String, dynamic>.from(
              widget.document['content_json'] as Map,
            )
          : <String, dynamic>{};

      await supabase
          .from('generated_documents')
          .update({
            'generation_status': 'generated',
            'content_json': {
              ...existing,
              'body': _body.text,
              ...local,
            },
          })
          .eq('id', widget.document['id']);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bid Document Data Entry')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.document['title']?.toString() ?? 'Bid Document',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _body,
            minLines: 14,
            maxLines: 25,
            decoration: const InputDecoration(
              labelText: 'Document Content / Data',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _saving ? null : _saveAndRegenerate,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              _saving
                  ? 'Generating…'
                  : 'Save & Regenerate on Letterhead',
            ),
          ),
        ],
      ),
    );
  }
}
