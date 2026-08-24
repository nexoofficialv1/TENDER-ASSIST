import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:public_file_saver/public_file_saver.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../theme.dart';

class DocumentDetailScreen extends StatefulWidget {
  const DocumentDetailScreen({
    super.key,
    required this.document,
    required this.companyName,
  });

  final Map<String, dynamic> document;
  final String companyName;

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  final _documentNumber = TextEditingController();
  final _holderName = TextEditingController();
  final _issuer = TextEditingController();
  final _notes = TextEditingController();

  final _saver = PublicFileSaver();

  DateTime? _issueDate;
  DateTime? _expiryDate;
  bool _saving = false;
  bool _copying = false;

  late Map<String, dynamic> _document;

  @override
  void initState() {
    super.initState();
    _document = Map<String, dynamic>.from(widget.document);

    final extracted = _document['extracted_fields'] is Map
        ? Map<String, dynamic>.from(_document['extracted_fields'] as Map)
        : <String, dynamic>{};

    _documentNumber.text =
        (extracted['document_number'] ?? '').toString();
    _holderName.text = (extracted['holder_name'] ?? '').toString();
    _issuer.text = (extracted['issuer'] ?? '').toString();
    _notes.text = (extracted['manual_notes'] ?? '').toString();

    _issueDate = _parseDate(_document['issue_date']);
    _expiryDate = _parseDate(_document['expiry_date']);
  }

  @override
  void dispose() {
    _documentNumber.dispose();
    _holderName.dispose();
    _issuer.dispose();
    _notes.dispose();
    super.dispose();
  }

  DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  String _date(DateTime? value) {
    if (value == null) return 'Not set';
    return DateFormat('dd MMM yyyy').format(value);
  }

  Uri? _localUri() {
    final raw = _document['local_uri']?.toString();
    if (raw == null || raw.isEmpty) return null;

    if (raw.startsWith('content://') ||
        raw.startsWith('file://') ||
        raw.startsWith('http://') ||
        raw.startsWith('https://')) {
      return Uri.tryParse(raw);
    }

    return Uri.file(raw);
  }

  Future<void> _openLocal() async {
    final uri = _localUri();
    if (uri == null) return;

    final ok = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No compatible file viewer found.')),
      );
    }
  }

  Future<void> _openCloud() async {
    final path = _document['storage_path']?.toString();
    if (path == null || path.isEmpty) return;

    try {
      final signed = await supabase.storage
          .from('company-documents')
          .createSignedUrl(path, 600);

      final uri = Uri.tryParse(signed);
      if (uri == null) throw Exception('Invalid cloud URL.');

      final ok = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!ok) throw Exception('No compatible viewer found.');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open cloud document: $e')),
        );
      }
    }
  }

  Future<void> _view() async {
    if (_localUri() != null) {
      await _openLocal();
    } else {
      await _openCloud();
    }
  }

  String _safe(String value) => value
      .replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  Future<void> _saveCloudCopyToPhone() async {
    final path = _document['storage_path']?.toString();
    if (path == null || path.isEmpty) return;

    setState(() => _copying = true);

    try {
      final bytes =
          await supabase.storage.from('company-documents').download(path);

      final saved = await _saver.saveBytes(
        bytes: bytes,
        fileName: _document['original_name']?.toString() ?? 'document',
        mimeType:
            _document['mime_type']?.toString() ?? 'application/pdf',
        subDir:
            'TenderAssist/${_safe(widget.companyName)}/Company Documents',
      );

      if (saved == null || !saved.isSuccess) {
        throw Exception('Phone save failed.');
      }

      final uri = saved.uri ?? saved.path;

      await supabase
          .from('company_documents')
          .update({
            'local_uri': uri,
            'local_file_name': saved.fileName,
            'storage_mode': 'hybrid',
          })
          .eq('id', _document['id']);

      if (!mounted) return;

      setState(() {
        _document = {
          ..._document,
          'local_uri': uri,
          'local_file_name': saved.fileName,
          'storage_mode': 'hybrid',
        };
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved to phone Downloads.')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save to phone failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _copying = false);
    }
  }

  Future<DateTime?> _pickDate(DateTime? current) {
    return showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(1980),
      lastDate: DateTime(2100),
    );
  }

  Future<void> _saveData() async {
    setState(() => _saving = true);

    try {
      final existing = _document['extracted_fields'] is Map
          ? Map<String, dynamic>.from(
              _document['extracted_fields'] as Map,
            )
          : <String, dynamic>{};

      await supabase
          .from('company_documents')
          .update({
            'issue_date': _issueDate == null
                ? null
                : DateFormat('yyyy-MM-dd').format(_issueDate!),
            'expiry_date': _expiryDate == null
                ? null
                : DateFormat('yyyy-MM-dd').format(_expiryDate!),
            'extracted_fields': {
              ...existing,
              'document_number': _documentNumber.text.trim(),
              'holder_name': _holderName.text.trim(),
              'issuer': _issuer.text.trim(),
              'manual_notes': _notes.text.trim(),
              'manual_entry_updated_at':
                  DateTime.now().toIso8601String(),
            },
          })
          .eq('id', _document['id']);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document data saved.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Data save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasLocal = _localUri() != null;
    final hasCloud =
        (_document['storage_path']?.toString().isNotEmpty ?? false);

    return Scaffold(
      appBar: AppBar(title: const Text('Document Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _document['document_type']?.toString() ?? 'Document',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _document['original_name']?.toString() ?? '',
            style: const TextStyle(color: TenderColors.muted),
          ),
          const SizedBox(height: 14),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: (hasLocal || hasCloud) ? _view : null,
                icon: const Icon(Icons.visibility_outlined),
                label: Text(hasLocal ? 'View from Phone' : 'View Cloud'),
              ),
              if (!hasLocal && hasCloud)
                OutlinedButton.icon(
                  onPressed: _copying ? null : _saveCloudCopyToPhone,
                  icon: const Icon(Icons.download_outlined),
                  label: Text(
                    _copying ? 'Saving…' : 'Save to Phone',
                  ),
                ),
            ],
          ),

          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(
                hasLocal
                    ? Icons.phone_android_outlined
                    : Icons.cloud_outlined,
              ),
              title: Text(
                hasLocal
                    ? 'Stored on phone'
                    : 'Cloud storage only',
              ),
              subtitle: Text(
                'Mode: ${_document['storage_mode'] ?? 'cloud'}',
              ),
            ),
          ),

          const SizedBox(height: 18),
          const Text(
            'Data Entry',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),

          TextField(
            controller: _documentNumber,
            decoration: const InputDecoration(
              labelText: 'Document / Certificate Number',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _holderName,
            decoration: const InputDecoration(
              labelText: 'Holder / Firm Name',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _issuer,
            decoration: const InputDecoration(
              labelText: 'Issued By / Authority',
            ),
          ),
          const SizedBox(height: 10),

          ListTile(
            onTap: () async {
              final value = await _pickDate(_issueDate);
              if (value != null && mounted) {
                setState(() => _issueDate = value);
              }
            },
            leading: const Icon(Icons.calendar_month_outlined),
            title: const Text('Issue Date'),
            subtitle: Text(_date(_issueDate)),
          ),
          ListTile(
            onTap: () async {
              final value = await _pickDate(_expiryDate);
              if (value != null && mounted) {
                setState(() => _expiryDate = value);
              }
            },
            leading: const Icon(Icons.event_busy_outlined),
            title: const Text('Expiry Date'),
            subtitle: Text(_date(_expiryDate)),
          ),

          TextField(
            controller: _notes,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Manual Notes / Important Details',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _saving ? null : _saveData,
            icon: const Icon(Icons.save_outlined),
            label: Text(_saving ? 'Saving…' : 'Save Data Entry'),
          ),
          const SizedBox(height: 10),
          const Text(
            'Manual data entry does not automatically mark a document '
            'as officially verified.',
            style: TextStyle(
              color: TenderColors.muted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
