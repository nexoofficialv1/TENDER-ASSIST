import 'package:flutter/material.dart';

import '../main.dart';
import '../theme.dart';

class CompanyProfileScreen extends StatefulWidget {
  const CompanyProfileScreen({super.key});

  @override
  State<CompanyProfileScreen> createState() => _CompanyProfileScreenState();
}

class _CompanyProfileScreenState extends State<CompanyProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _legalName = TextEditingController();
  final _tradeName = TextEditingController();
  final _businessType = TextEditingController();
  final _pan = TextEditingController();
  final _gstin = TextEditingController();
  final _udyam = TextEditingController();
  final _tradeLicense = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _categories = TextEditingController();

  String? _companyId;
  bool _dsc = false;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _legalName,
      _tradeName,
      _businessType,
      _pan,
      _gstin,
      _udyam,
      _tradeLicense,
      _email,
      _phone,
      _address,
      _categories,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await supabase
          .from('companies')
          .select(
            'id,legal_name,trade_name,business_type,pan,gstin,udyam_no,'
            'trade_license_no,email,phone,address,work_categories,dsc_available',
          )
          .limit(1);

      if (rows.isNotEmpty) {
        final row = Map<String, dynamic>.from(rows.first);
        _companyId = row['id'] as String?;
        _legalName.text = (row['legal_name'] ?? '').toString();
        _tradeName.text = (row['trade_name'] ?? '').toString();
        _businessType.text = (row['business_type'] ?? '').toString();
        _pan.text = (row['pan'] ?? '').toString();
        _gstin.text = (row['gstin'] ?? '').toString();
        _udyam.text = (row['udyam_no'] ?? '').toString();
        _tradeLicense.text = (row['trade_license_no'] ?? '').toString();
        _email.text = (row['email'] ?? '').toString();
        _phone.text = (row['phone'] ?? '').toString();

        final address = row['address'];
        if (address is Map) {
          _address.text = (address['full_address'] ?? '').toString();
        }

        final cats = row['work_categories'];
        if (cats is List) {
          _categories.text = cats.map((e) => e.toString()).join(', ');
        }
        _dsc = row['dsc_available'] == true;
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load company profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final user = supabase.auth.currentUser;
    if (user == null) return;

    setState(() => _saving = true);
    final categories = _categories.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final payload = <String, dynamic>{
      'legal_name': _legalName.text.trim(),
      'trade_name': _tradeName.text.trim().isEmpty ? null : _tradeName.text.trim(),
      'business_type':
          _businessType.text.trim().isEmpty ? null : _businessType.text.trim(),
      'pan': _pan.text.trim().isEmpty ? null : _pan.text.trim().toUpperCase(),
      'gstin': _gstin.text.trim().isEmpty ? null : _gstin.text.trim().toUpperCase(),
      'udyam_no': _udyam.text.trim().isEmpty ? null : _udyam.text.trim(),
      'trade_license_no':
          _tradeLicense.text.trim().isEmpty ? null : _tradeLicense.text.trim(),
      'email': _email.text.trim().isEmpty ? user.email : _email.text.trim(),
      'phone': _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      'address': {'full_address': _address.text.trim()},
      'work_categories': categories,
      'dsc_available': _dsc,
      'profile_status': 'active',
    };

    try {
      if (_companyId == null) {
        final inserted = await supabase
            .from('companies')
            .insert({...payload, 'created_by': user.id})
            .select('id')
            .single();
        _companyId = inserted['id'] as String;
      } else {
        await supabase.from('companies').update(payload).eq('id', _companyId!);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Company profile saved successfully')),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile save failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String label, {String? hint}) =>
      InputDecoration(labelText: label, hintText: hint);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Company Profile')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Business identity',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _legalName,
                    decoration: _dec('Legal / Firm Name *'),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Legal name is required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _tradeName,
                    decoration: _dec('Trade Name'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _businessType,
                    decoration: _dec(
                      'Business Type',
                      hint: 'Proprietorship / Partnership / LLP / Pvt Ltd',
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Registration & tax',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(controller: _pan, decoration: _dec('PAN')),
                  const SizedBox(height: 10),
                  TextFormField(controller: _gstin, decoration: _dec('GSTIN')),
                  const SizedBox(height: 10),
                  TextFormField(controller: _udyam, decoration: _dec('Udyam / MSME No.')),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _tradeLicense,
                    decoration: _dec('Trade Licence / Registration No.'),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Contact & capability',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _dec('Email'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: _dec('Phone'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _address,
                    maxLines: 2,
                    decoration: _dec('Business Address'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _categories,
                    maxLines: 2,
                    decoration: _dec(
                      'Work Categories',
                      hint: 'Road, Building, Electrical, Water Pipeline, Supply',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _dsc,
                    onChanged: (v) => setState(() => _dsc = v),
                    title: const Text(
                      'Digital Signature Certificate (DSC) available',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Saving…' : 'Save Company Profile'),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Tender Assist uses this data only for document readiness and '
                    'tender eligibility matching.',
                    style: TextStyle(color: TenderColors.muted, fontSize: 12),
                  ),
                ],
              ),
            ),
    );
  }
}
