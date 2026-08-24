import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../main.dart';
import '../theme.dart';

class CompanyDataEntryScreen extends StatefulWidget {
  const CompanyDataEntryScreen({
    super.key,
    required this.companyId,
  });

  final String companyId;

  @override
  State<CompanyDataEntryScreen> createState() =>
      _CompanyDataEntryScreenState();
}

class _CompanyDataEntryScreenState extends State<CompanyDataEntryScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _financials = [];
  List<Map<String, dynamic>> _experience = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);

    try {
      final result = await Future.wait([
        supabase
            .from('company_financials')
            .select(
              'id,financial_year,turnover,net_worth,itr_filed,audited',
            )
            .eq('company_id', widget.companyId)
            .order('financial_year', ascending: false),
        supabase
            .from('company_experience')
            .select(
              'id,title,department,category,work_value,start_date,'
              'completion_date,location_text,credential_verified',
            )
            .eq('company_id', widget.companyId)
            .order('created_at', ascending: false),
      ]);

      _financials = (result[0] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      _experience = (result[1] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _money(dynamic value) {
    final n = num.tryParse('${value ?? ''}');
    if (n == null) return 'Not entered';
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(n);
  }

  Future<void> _addFinancial([Map<String, dynamic>? row]) async {
    final year = TextEditingController(
      text: row?['financial_year']?.toString() ?? '',
    );
    final turnover = TextEditingController(
      text: row?['turnover']?.toString() ?? '',
    );
    final netWorth = TextEditingController(
      text: row?['net_worth']?.toString() ?? '',
    );
    var itr = row?['itr_filed'] == true;
    var audited = row?['audited'] == true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            row == null ? 'Add Financial Year' : 'Edit Financial Year',
          ),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(
                  controller: year,
                  decoration: const InputDecoration(
                    labelText: 'Financial Year',
                    hintText: '2025-26',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: turnover,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Turnover (₹)'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: netWorth,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Net Worth (₹)'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: itr,
                  onChanged: (v) =>
                      setDialogState(() => itr = v ?? false),
                  title: const Text('ITR Filed'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: audited,
                  onChanged: (v) =>
                      setDialogState(() => audited = v ?? false),
                  title: const Text('Audited'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (year.text.trim().isEmpty) return;

                final payload = {
                  'company_id': widget.companyId,
                  'financial_year': year.text.trim(),
                  'turnover': double.tryParse(
                    turnover.text.replaceAll(',', '').trim(),
                  ),
                  'net_worth': double.tryParse(
                    netWorth.text.replaceAll(',', '').trim(),
                  ),
                  'itr_filed': itr,
                  'audited': audited,
                };

                if (row == null) {
                  await supabase.from('company_financials').upsert(
                        payload,
                        onConflict: 'company_id,financial_year',
                      );
                } else {
                  await supabase
                      .from('company_financials')
                      .update(payload)
                      .eq('id', row['id']);
                }

                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    year.dispose();
    turnover.dispose();
    netWorth.dispose();

    if (saved == true) await _load();
  }

  Future<void> _addExperience([Map<String, dynamic>? row]) async {
    final title =
        TextEditingController(text: row?['title']?.toString() ?? '');
    final department = TextEditingController(
      text: row?['department']?.toString() ?? '',
    );
    final category = TextEditingController(
      text: row?['category']?.toString() ?? '',
    );
    final value = TextEditingController(
      text: row?['work_value']?.toString() ?? '',
    );
    final location = TextEditingController(
      text: row?['location_text']?.toString() ?? '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title:
            Text(row == null ? 'Add Work Experience' : 'Edit Experience'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: title,
                decoration:
                    const InputDecoration(labelText: 'Work / Project Title'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: department,
                decoration:
                    const InputDecoration(labelText: 'Department / Client'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: category,
                decoration:
                    const InputDecoration(labelText: 'Work Category'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: value,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Work Value (₹)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: location,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (title.text.trim().isEmpty) return;

              final payload = {
                'company_id': widget.companyId,
                'title': title.text.trim(),
                'department': department.text.trim().isEmpty
                    ? null
                    : department.text.trim(),
                'category': category.text.trim().isEmpty
                    ? null
                    : category.text.trim(),
                'work_value': double.tryParse(
                  value.text.replaceAll(',', '').trim(),
                ),
                'location_text': location.text.trim().isEmpty
                    ? null
                    : location.text.trim(),
                if (row == null) 'credential_verified': false,
              };

              if (row == null) {
                await supabase.from('company_experience').insert(payload);
              } else {
                await supabase
                    .from('company_experience')
                    .update(payload)
                    .eq('id', row['id']);
              }

              if (dialogContext.mounted) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    title.dispose();
    department.dispose();
    category.dispose();
    value.dispose();
    location.dispose();

    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Business Data Entry')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Financial Data',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () => _addFinancial(),
              icon: const Icon(Icons.add),
              label: const Text('Add Financial Year'),
            ),
            const SizedBox(height: 8),

            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_financials.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No financial data yet.'),
                ),
              )
            else
              ..._financials.map(
                (row) => Card(
                  child: ListTile(
                    onTap: () => _addFinancial(row),
                    title: Text(
                      row['financial_year']?.toString() ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    subtitle: Text(
                      'Turnover: ${_money(row['turnover'])}\n'
                      'Net worth: ${_money(row['net_worth'])}',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                  ),
                ),
              ),

            const SizedBox(height: 24),
            const Text(
              'Work Experience / Credentials',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () => _addExperience(),
              icon: const Icon(Icons.add),
              label: const Text('Add Work Experience'),
            ),
            const SizedBox(height: 8),

            if (!_loading && _experience.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No experience data yet.'),
                ),
              )
            else
              ..._experience.map(
                (row) => Card(
                  child: ListTile(
                    onTap: () => _addExperience(row),
                    title: Text(
                      row['title']?.toString() ?? 'Work',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    subtitle: Text(
                      '${row['department'] ?? 'Department not entered'}\n'
                      'Value: ${_money(row['work_value'])}',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
