import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../main.dart';
import '../theme.dart';

class CompanyBrandingScreen extends StatefulWidget {
  const CompanyBrandingScreen({
    super.key,
    required this.companyId,
    required this.companyName,
  });

  final String companyId;
  final String companyName;

  @override
  State<CompanyBrandingScreen> createState() => _CompanyBrandingScreenState();
}

class _CompanyBrandingScreenState extends State<CompanyBrandingScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _logoPath;
  String? _logoName;
  String? _letterheadPath;
  String? _letterheadName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final row = await supabase
          .from('companies')
          .select('branding')
          .eq('id', widget.companyId)
          .single();

      final branding = row['branding'] is Map
          ? Map<String, dynamic>.from(row['branding'] as Map)
          : <String, dynamic>{};

      _logoPath = branding['logo_path']?.toString();
      _logoName = branding['logo_name']?.toString();
      _letterheadPath = branding['letterhead_path']?.toString();
      _letterheadName = branding['letterhead_name']?.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<String?> _copyBrandFile(
    PlatformFile picked,
    String kind,
  ) async {
    final root = await getApplicationDocumentsDirectory();
    final dir = Directory(
      '${root.path}/tender_assist_branding/${widget.companyId}',
    );
    await dir.create(recursive: true);

    final ext = picked.name.contains('.')
        ? picked.name.split('.').last.toLowerCase()
        : 'png';

    final file = File('${dir.path}/$kind.$ext');
    final bytes = await picked.readAsBytes();
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> _pickLogo() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg'],
    );
    if (picked == null) return;

    final path = await _copyBrandFile(picked, 'logo');
    if (!mounted) return;

    setState(() {
      _logoPath = path;
      _logoName = picked.name;
    });
  }

  Future<void> _pickLetterhead() async {
    final picked = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['png', 'jpg', 'jpeg'],
    );
    if (picked == null) return;

    final path = await _copyBrandFile(picked, 'letterhead');
    if (!mounted) return;

    setState(() {
      _letterheadPath = path;
      _letterheadName = picked.name;
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);

    try {
      await supabase.from('companies').update({
        'branding': {
          'logo_path': _logoPath,
          'logo_name': _logoName,
          'letterhead_path': _letterheadPath,
          'letterhead_name': _letterheadName,
          'storage': 'device_local',
          'updated_at': DateTime.now().toIso8601String(),
        },
      }).eq('id', widget.companyId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Company branding saved.')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Branding save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _preview(String? path, String label) {
    if (path == null || !File(path).existsSync()) {
      return Container(
        height: 120,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border.all(color: TenderColors.line),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          '$label not selected',
          style: const TextStyle(color: TenderColors.muted),
        ),
      );
    }

    return Container(
      height: 150,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: TenderColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Image.file(
        File(path),
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => const Center(
          child: Text('Could not preview image'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Company Branding')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  widget.companyName,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Logo/letterhead device-এ local থাকবে। Bid documents '
                  'generate করার সময় এগুলো automatically ব্যবহার হবে.',
                  style: TextStyle(
                    color: TenderColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),

                const Text(
                  'Company Logo',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                _preview(_logoPath, 'Logo'),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _pickLogo,
                  icon: const Icon(Icons.image_outlined),
                  label: Text(
                    _logoName == null ? 'Select Logo' : 'Replace Logo',
                  ),
                ),

                const SizedBox(height: 22),
                const Text(
                  'Company Letterhead',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                _preview(_letterheadPath, 'Letterhead'),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _pickLetterhead,
                  icon: const Icon(Icons.article_outlined),
                  label: Text(
                    _letterheadName == null
                        ? 'Select Letterhead Image'
                        : 'Replace Letterhead',
                  ),
                ),

                const SizedBox(height: 10),
                const Text(
                  'Best result: clean PNG/JPG letterhead image. If no full '
                  'letterhead is selected, Tender Assist will create a header '
                  'using the company logo + profile details.',
                  style: TextStyle(
                    color: TenderColors.muted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 20),

                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving…' : 'Save Branding'),
                ),
              ],
            ),
    );
  }
}
