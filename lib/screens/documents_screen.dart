import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:public_file_saver/public_file_saver.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import '../theme.dart';
import 'company_branding_screen.dart';
import 'company_data_entry_screen.dart';
import 'company_profile_screen.dart';
import 'document_detail_screen.dart';
import 'document_maker_screen.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({
    super.key,
    this.refreshToken = 0,
  });

  final int refreshToken;

  static const docs = <(String, String)>[
    ('PAN Card', 'Core identity / tax'),
    ('GST Registration', 'Usually required for business tenders'),
    ('Trade Licence / Registration', 'Business validity'),
    ('Udyam / MSME Certificate', 'MSME benefits where applicable'),
    ('ITR – Last 3 Years', 'Financial eligibility'),
    ('Balance Sheet – Last 3 Years', 'Financial capacity'),
    ('CA Turnover Certificate', 'Turnover criteria'),
    ('Work Orders', 'Experience evidence'),
    ('Completion Certificates', 'Credential / similar work proof'),
    ('Bank Solvency Certificate', 'Tender-specific financial proof'),
    ('Digital Signature Certificate (DSC)', 'Official e-tender submission'),
    ('PF / ESI / Labour documents', 'Where tender conditions require'),
    ('Non-blacklisting Declaration', 'Tender-specific draft'),
    ('Power of Attorney / Authorization', 'Tender-specific signing authority'),
  ];

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _saver = PublicFileSaver();

  bool _loading = true;
  bool _cloudBackup = false;
  String? _companyId;
  String? _companyName;
  String? _uploadingType;
  Map<String, Map<String, dynamic>> _latestByType = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant DocumentsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshToken != widget.refreshToken) {
      _load();
    }
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);

    try {
      final companies =
          await supabase.from('companies').select('id,legal_name').limit(1);

      if (companies.isEmpty) {
        _companyId = null;
        _companyName = null;
        _latestByType = {};
        return;
      }

      _companyId = companies.first['id'].toString();
      _companyName = companies.first['legal_name']?.toString();

      final rows = await supabase
          .from('company_documents')
          .select(
            'id,document_type,original_name,verification_status,issue_date,'
            'expiry_date,storage_path,mime_type,file_size_bytes,'
            'extracted_fields,verification_notes,storage_mode,local_uri,'
            'local_file_name,created_at,updated_at',
          )
          .eq('company_id', _companyId!)
          .order('created_at', ascending: false);

      final mapped = <String, Map<String, dynamic>>{};
      for (final raw in rows) {
        final row = Map<String, dynamic>.from(raw);
        final type = row['document_type']?.toString() ?? '';
        mapped.putIfAbsent(type, () => row);
      }

      _latestByType = mapped;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _safe(String value) => value
      .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  String? _mime(String name) {
    final parts = name.toLowerCase().split('.');
    if (parts.length < 2) return null;

    return switch (parts.last) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      'docx' =>
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xlsx' =>
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      _ => null,
    };
  }

  Future<void> _setupCompany() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CompanyProfileScreen()),
    );
    if (changed == true || mounted) await _load();
  }

  Future<void> _branding() async {
    if (_companyId == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CompanyBrandingScreen(
          companyId: _companyId!,
          companyName: _companyName ?? 'Company',
        ),
      ),
    );
  }

  Future<void> _businessData() async {
    if (_companyId == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CompanyDataEntryScreen(
          companyId: _companyId!,
        ),
      ),
    );
  }

  Future<void> _details(Map<String, dynamic> document) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DocumentDetailScreen(
          document: document,
          companyName: _companyName ?? 'Company',
        ),
      ),
    );

    if (changed == true) await _load();
  }

  Future<void> _pickAndStore(String documentType) async {
    if (_companyId == null) {
      await _setupCompany();
      if (_companyId == null) return;
    }

    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const [
        'pdf',
        'jpg',
        'jpeg',
        'png',
        'docx',
        'xlsx',
      ],
    );
    if (picked == null) return;

    final mimeType = _mime(picked.name);
    if (mimeType == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unsupported file type. Use PDF, JPG, PNG, DOCX or XLSX.',
            ),
          ),
        );
      }
      return;
    }

    final user = supabase.auth.currentUser;
    if (user == null) return;

    setState(() => _uploadingType = documentType);

    try {
      final bytes = await picked.readAsBytes();
      final companyName = _safe(_companyName ?? 'Company');
      final subDir =
          'TenderAssist/$companyName/Company Documents/${_safe(documentType)}';

      final local = await _saver.saveBytes(
        bytes: bytes,
        fileName: picked.name,
        mimeType: mimeType,
        subDir: subDir,
      );

      if (local == null || !local.isSuccess) {
        throw Exception('Could not save document to phone.');
      }

      final localUri = local.uri ?? local.path;
      String? cloudPath;

      if (_cloudBackup) {
        final stamp = DateTime.now().millisecondsSinceEpoch;
        cloudPath =
            '${_companyId!}/${_safe(documentType)}/${stamp}_${_safe(picked.name)}';

        await supabase.storage
            .from('company-documents')
            .uploadBinary(
              cloudPath,
              bytes,
              fileOptions: FileOptions(
                upsert: false,
                contentType: mimeType,
              ),
            );
      }

      try {
        await supabase.from('company_documents').insert({
          'company_id': _companyId,
          'uploaded_by': user.id,
          'document_type': documentType,
          'original_name': picked.name,
          'storage_path': cloudPath,
          'mime_type': mimeType,
          'file_size_bytes': await picked.length(),
          'verification_status': 'pending',
          'storage_mode': _cloudBackup ? 'hybrid' : 'local',
          'local_uri': localUri,
          'local_file_name': local.fileName,
        });
      } catch (e) {
        if (cloudPath != null) {
          await supabase.storage
              .from('company-documents')
              .remove([cloudPath]);
        }
        rethrow;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _cloudBackup
                ? '$documentType saved to phone + cloud backup.'
                : '$documentType saved to phone.',
          ),
        ),
      );

      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Document save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingType = null);
    }
  }

  Color _statusColor(String status) => switch (status) {
        'verified' => const Color(0xFF188A62),
        'rejected' || 'expired' => const Color(0xFFBF3B3B),
        'needs_review' => TenderColors.orange,
        _ => TenderColors.blue,
      };

  Widget _card((String, String) item) {
    final latest = _latestByType[item.$1];
    final uploaded = latest != null;
    final busy = _uploadingType == item.$1;
    final status =
        latest?['verification_status']?.toString() ?? 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFF0F6FF),
                  foregroundColor: TenderColors.blue,
                  child: Icon(Icons.description_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.$1,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        uploaded
                            ? latest['original_name']?.toString() ?? item.$2
                            : item.$2,
                        style: const TextStyle(
                          color: TenderColors.muted,
                          fontSize: 12,
                        ),
                      ),
                      if (uploaded) ...[
                        const SizedBox(height: 4),
                        Text(
                          '${latest['storage_mode'] ?? 'cloud'} • $status',
                          style: TextStyle(
                            color: _statusColor(status),
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (busy)
                  const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Wrap(
                spacing: 8,
                children: [
                  if (uploaded)
                    OutlinedButton.icon(
                      onPressed: busy ? null : () => _details(latest),
                      icon: const Icon(
                        Icons.visibility_outlined,
                        size: 17,
                      ),
                      label: const Text('View / Details'),
                    ),
                  FilledButton.tonalIcon(
                    onPressed:
                        busy ? null : () => _pickAndStore(item.$1),
                    icon: Icon(
                      uploaded
                          ? Icons.sync_outlined
                          : Icons.add_to_drive_outlined,
                      size: 17,
                    ),
                    label: Text(uploaded ? 'Replace' : 'Add'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final verified = _latestByType.values
        .where((e) => e['verification_status'] == 'verified')
        .length;
    final readiness =
        (verified / DocumentsScreen.docs.length * 100).round();

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            const Text(
              'My Documents',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            if (_loading) ...[
              const LinearProgressIndicator(minHeight: 3),
              const SizedBox(height: 8),
            ],
            Text(
              _companyId == null
                  ? 'Company profile required.'
                  : '${_companyName ?? 'Company'} • Local-first Vault',
              style: const TextStyle(color: TenderColors.muted),
            ),
            const SizedBox(height: 12),

            if (_companyId == null)
              Card(
                child: ListTile(
                  onTap: _setupCompany,
                  leading: const Icon(Icons.business_outlined),
                  title: const Text('Set up Company Profile'),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_android,
                          color: TenderColors.teal,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Document Readiness: $readiness%',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _cloudBackup,
                      onChanged: (v) =>
                          setState(() => _cloudBackup = v),
                      title: const Text(
                        'Cloud backup for new documents',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        _cloudBackup
                            ? 'New files will be saved to phone + Supabase.'
                            : 'Default: phone only. Server stores metadata only.',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _companyId == null ? null : _branding,
                    icon: const Icon(Icons.branding_watermark_outlined),
                    label: const Text('Logo & Letterhead'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _companyId == null ? null : _businessData,
                    icon: const Icon(Icons.edit_document),
                    label: const Text('Business Data'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _companyId == null
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const DocumentMakerScreen(),
                        ),
                      ),
              icon: const Icon(Icons.edit_document),
              label: const Text(
                'Create Invoice / Bid Letter / Certificate',
              ),
            ),
            const SizedBox(height: 16),
            ...DocumentsScreen.docs.map(_card),
          ],
        ),
      ),
    );
  }
}
