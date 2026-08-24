import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import '../theme.dart';
import 'company_profile_screen.dart';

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
  bool _loading = true;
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

      final company = Map<String, dynamic>.from(companies.first);
      _companyId = company['id'] as String;
      _companyName = company['legal_name']?.toString();

      final rows = await supabase
          .from('company_documents')
          .select(
            'id,document_type,original_name,verification_status,expiry_date,'
            'storage_path,created_at',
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Document vault load failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _safe(String value) => value
      .replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');

  String _mime(String name) {
    final ext = name.toLowerCase().split('.').last;
    return switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => 'application/octet-stream',
    };
  }

  Future<void> _setupCompany() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const CompanyProfileScreen()),
    );

    if (changed == true || mounted) {
      await _load();
    }
  }

  Future<void> _pickAndUpload(String documentType) async {
    if (_companyId == null) {
      await _load();
      if (_companyId == null) {
        await _setupCompany();
        if (_companyId == null) return;
      }
    }

    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );

    if (picked == null) return;

    final localPath = picked.path;
    if (localPath == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selected file path is unavailable.'),
          ),
        );
      }
      return;
    }

    final user = supabase.auth.currentUser;
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in first.')),
        );
      }
      return;
    }

    final fileSize = await picked.length();

    if (mounted) setState(() => _uploadingType = documentType);

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final storagePath =
        '${_companyId!}/${_safe(documentType)}/${stamp}_${_safe(picked.name)}';

    try {
      await supabase.storage.from('company-documents').upload(
            storagePath,
            File(localPath),
            fileOptions: const FileOptions(upsert: false),
          );

      try {
        await supabase.from('company_documents').insert({
          'company_id': _companyId,
          'uploaded_by': user.id,
          'document_type': documentType,
          'original_name': picked.name,
          'storage_path': storagePath,
          'mime_type': _mime(picked.name),
          'file_size_bytes': fileSize,
          'verification_status': 'pending',
        });
      } catch (e) {
        await supabase.storage.from('company-documents').remove([storagePath]);
        rethrow;
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$documentType uploaded successfully. Verification pending.',
          ),
        ),
      );

      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingType = null);
    }
  }

  String _statusLabel(String status) => switch (status) {
        'verified' => 'Verified',
        'processing' => 'Processing',
        'needs_review' => 'Review',
        'rejected' => 'Rejected',
        'expired' => 'Expired',
        _ => 'Pending',
      };

  Color _statusColor(String status) => switch (status) {
        'verified' => const Color(0xFF188A62),
        'rejected' || 'expired' => const Color(0xFFBF3B3B),
        'needs_review' => TenderColors.orange,
        _ => TenderColors.blue,
      };

  Widget _documentCard((String, String) item) {
    final latest = _latestByType[item.$1];
    final status = latest?['verification_status']?.toString() ?? 'pending';
    final busy = _uploadingType == item.$1;
    final uploaded = latest != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                      height: 1.3,
                    ),
                  ),
                  if (uploaded) ...[
                    const SizedBox(height: 5),
                    Text(
                      _statusLabel(status),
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
            const SizedBox(width: 10),
            busy
                ? const SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  )
                : FilledButton.tonalIcon(
                    onPressed: () => _pickAndUpload(item.$1),
                    icon: Icon(
                      uploaded
                          ? Icons.sync_outlined
                          : Icons.upload_file_outlined,
                      size: 17,
                    ),
                    label: Text(uploaded ? 'Replace' : 'Upload'),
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
        (verified / DocumentsScreen.docs.length * 100).round().clamp(0, 100);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'My Documents',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _loading ? null : _load,
                  tooltip: 'Refresh',
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _companyId == null
                  ? 'Company profile load হয়নি। Refresh করুন অথবা profile setup করুন.'
                  : '${_companyName ?? 'Company'} • Private Document Vault',
              style: const TextStyle(
                color: TenderColors.muted,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            if (_companyId == null)
              Card(
                child: ListTile(
                  onTap: _setupCompany,
                  leading: const Icon(
                    Icons.business_outlined,
                    color: TenderColors.blue,
                  ),
                  title: const Text(
                    'Set up / Reload Company Profile',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: const Text(
                    'A company profile is required for document upload.',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: TenderColors.line),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFFE8FBF9),
                    foregroundColor: TenderColors.teal,
                    child: Icon(Icons.fact_check_outlined),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Document Readiness: $readiness%',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _companyId == null
                              ? 'Load company profile to activate Upload.'
                              : 'Use Upload / Replace beside each document.',
                          style: const TextStyle(
                            color: TenderColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_loading)
                    const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ...DocumentsScreen.docs.map(_documentCard),
          ],
        ),
      ),
    );
  }
}
