import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../main.dart';
import '../services/document_maker_pdf_service.dart';
import '../services/created_document_service.dart';
import '../theme.dart';
import 'company_branding_screen.dart';
import 'company_profile_screen.dart';
import 'generated_pdf_preview_screen.dart';

class DocumentMakerScreen extends StatefulWidget {
  const DocumentMakerScreen({super.key});

  @override
  State<DocumentMakerScreen> createState() => _DocumentMakerScreenState();
}

class _DocumentMakerScreenState extends State<DocumentMakerScreen> {
  bool _loading = true;
  Map<String, dynamic>? _company;

  @override
  void initState() {
    super.initState();
    _loadCompany();
  }

  Future<void> _loadCompany() async {
    if (mounted) setState(() => _loading = true);

    try {
      final rows = await supabase
          .from('companies')
          .select(
            'id,legal_name,trade_name,pan,gstin,phone,email,address,branding',
          )
          .limit(1);

      _company = rows.isEmpty
          ? null
          : Map<String, dynamic>.from(rows.first);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setupCompany() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const CompanyProfileScreen(),
      ),
    );
    if (changed == true) await _loadCompany();
  }

  Future<void> _branding() async {
    final company = _company;
    if (company == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CompanyBrandingScreen(
          companyId: company['id'].toString(),
          companyName:
              company['legal_name']?.toString() ?? 'Company',
        ),
      ),
    );
    await _loadCompany();
  }

  Future<void> _openMaker(Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final company = _company;

    return Scaffold(
      appBar: AppBar(title: const Text('Document Maker')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
              children: [
                const Text(
                  'Create Business Documents',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Invoice, Bid Letter, self-certificate and tender letters '
                  'will be generated on your company letterhead and saved '
                  'directly to your phone.',
                  style: TextStyle(
                    color: TenderColors.muted,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                if (company == null)
                  Card(
                    child: ListTile(
                      onTap: _setupCompany,
                      leading: const Icon(
                        Icons.business_outlined,
                        color: TenderColors.blue,
                      ),
                      title: const Text(
                        'Company Profile required',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      subtitle: const Text(
                        'Create your company profile before making documents.',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                  )
                else
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.business),
                      ),
                      title: Text(
                        company['legal_name']?.toString() ?? 'Company',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      subtitle: const Text(
                        'Logo / letterhead is applied automatically.',
                      ),
                      trailing: TextButton(
                        onPressed: _branding,
                        child: const Text('Branding'),
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                Card(
                  color: const Color(0xFFEFF7FF),
                  child: ListTile(
                    enabled: company != null,
                    onTap: company == null
                        ? null
                        : () => _openMaker(
                              CreatedDocumentsHistoryScreen(
                                company: company,
                              ),
                            ),
                    leading: const Icon(
                      Icons.history_rounded,
                      color: TenderColors.blue,
                    ),
                    title: const Text(
                      'My Created Documents',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    subtitle: const Text(
                      'Saved invoices, bid letters, certificates and covering letters. Reopen and edit anytime.',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
                const SizedBox(height: 10),
                _MakerCard(
                  icon: Icons.receipt_long_outlined,
                  title: 'Create Invoice',
                  subtitle:
                      'Customer, items, quantity, rate, GST and total.',
                  enabled: company != null,
                  onTap: () => _openMaker(
                    InvoiceMakerScreen(company: company!),
                  ),
                ),
                _MakerCard(
                  icon: Icons.mail_outline,
                  title: 'Create Bid Letter',
                  subtitle:
                      'Tender reference, authority, subject and editable bid letter.',
                  enabled: company != null,
                  onTap: () => _openMaker(
                    LetterMakerScreen(
                      company: company!,
                      template: LetterTemplate.bidLetter,
                    ),
                  ),
                ),
                _MakerCard(
                  icon: Icons.workspace_premium_outlined,
                  title: 'Create Certificate',
                  subtitle:
                      'Company-issued self-certificate / self-certification.',
                  enabled: company != null,
                  onTap: () => _openMaker(
                    LetterMakerScreen(
                      company: company!,
                      template: LetterTemplate.certificate,
                    ),
                  ),
                ),
                _MakerCard(
                  icon: Icons.fact_check_outlined,
                  title: 'Declaration / Undertaking',
                  subtitle:
                      'Editable declaration or undertaking on letterhead.',
                  enabled: company != null,
                  onTap: () => _openMaker(
                    LetterMakerScreen(
                      company: company!,
                      template: LetterTemplate.declaration,
                    ),
                  ),
                ),
                _MakerCard(
                  icon: Icons.person_pin_outlined,
                  title: 'Authorization Letter',
                  subtitle:
                      'Authorize signatory or representative for a tender.',
                  enabled: company != null,
                  onTap: () => _openMaker(
                    LetterMakerScreen(
                      company: company!,
                      template: LetterTemplate.authorization,
                    ),
                  ),
                ),
                _MakerCard(
                  icon: Icons.gpp_good_outlined,
                  title: 'Non-Blacklisting Certificate',
                  subtitle:
                      'Company self-declaration for non-blacklisting.',
                  enabled: company != null,
                  onTap: () => _openMaker(
                    LetterMakerScreen(
                      company: company!,
                      template: LetterTemplate.nonBlacklisting,
                    ),
                  ),
                ),
                _MakerCard(
                  icon: Icons.description_outlined,
                  title: 'Covering Letter',
                  subtitle:
                      'General tender covering / submission letter.',
                  enabled: company != null,
                  onTap: () => _openMaker(
                    LetterMakerScreen(
                      company: company!,
                      template: LetterTemplate.covering,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8E8),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'Tender Assist can generate company-issued letters, '
                    'invoices and self-certifications. It cannot create a '
                    'legally valid Bank Solvency Certificate, CA Certificate, '
                    'DSC, Government licence, EMD receipt or other '
                    'third-party/statutory certificate.',
                    style: TextStyle(
                      color: TenderColors.muted,
                      height: 1.4,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _MakerCard extends StatelessWidget {
  const _MakerCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        enabled: enabled,
        onTap: enabled ? onTap : null,
        leading: Icon(icon, color: TenderColors.blue),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _InvoiceItemController {
  final description = TextEditingController();
  final quantity = TextEditingController(text: '1');
  final rate = TextEditingController();
  final gst = TextEditingController(text: '18');

  void dispose() {
    description.dispose();
    quantity.dispose();
    rate.dispose();
    gst.dispose();
  }
}

class InvoiceMakerScreen extends StatefulWidget {
  const InvoiceMakerScreen({
    super.key,
    required this.company,
    this.existing,
  });

  final Map<String, dynamic> company;
  final Map<String, dynamic>? existing;

  @override
  State<InvoiceMakerScreen> createState() => _InvoiceMakerScreenState();
}

class _InvoiceMakerScreenState extends State<InvoiceMakerScreen> {
  final _service = DocumentMakerPdfService();
  final _history = CreatedDocumentService();
  String? _recordId;

  final _invoiceNo = TextEditingController(
    text: 'INV-${DateFormat('yyyyMMdd-HHmm').format(DateTime.now())}',
  );
  final _billedTo = TextEditingController();
  final _address = TextEditingController();
  final _poNo = TextEditingController();
  final _notes = TextEditingController();

  final List<_InvoiceItemController> _items = [
    _InvoiceItemController(),
  ];

  DateTime _invoiceDate = DateTime.now();
  bool _generating = false;

  @override
  void initState() {
    super.initState();
    _hydrateExisting();
  }

  void _hydrateExisting() {
    final existing = widget.existing;
    if (existing == null) return;

    _recordId = existing['id']?.toString();

    final data = existing['source_data'] is Map
        ? Map<String, dynamic>.from(existing['source_data'] as Map)
        : <String, dynamic>{};

    _invoiceNo.text =
        data['invoice_no']?.toString() ?? _invoiceNo.text;
    _billedTo.text = data['billed_to']?.toString() ?? '';
    _address.text = data['billing_address']?.toString() ?? '';
    _poNo.text = data['po_no']?.toString() ?? '';
    _notes.text = data['notes']?.toString() ?? '';

    final parsedDate = DateTime.tryParse(
      data['invoice_date']?.toString() ?? '',
    );
    if (parsedDate != null) _invoiceDate = parsedDate;

    final rawItems = data['items'];
    if (rawItems is List && rawItems.isNotEmpty) {
      for (final item in _items) {
        item.dispose();
      }
      _items.clear();

      for (final raw in rawItems.whereType<Map>()) {
        final map = Map<String, dynamic>.from(raw);
        final controller = _InvoiceItemController();
        controller.description.text =
            map['description']?.toString() ?? '';
        controller.quantity.text =
            map['quantity']?.toString() ?? '1';
        controller.rate.text =
            map['rate']?.toString() ?? '';
        controller.gst.text =
            map['gst_percent']?.toString() ?? '18';
        _items.add(controller);
      }
    }
  }

  @override
  void dispose() {
    _invoiceNo.dispose();
    _billedTo.dispose();
    _address.dispose();
    _poNo.dispose();
    _notes.dispose();
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  void _addItem() {
    setState(() => _items.add(_InvoiceItemController()));
  }

  void _removeItem(int index) {
    if (_items.length == 1) return;
    final item = _items.removeAt(index);
    item.dispose();
    setState(() {});
  }

  Future<void> _openResult(Map<String, dynamic> result) async {
    await showGeneratedPdfPreview(
      context,
      result,
      title: 'Invoice Preview',
    );
  }

  Future<void> _generate() async {
    if (_invoiceNo.text.trim().isEmpty ||
        _billedTo.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invoice No. and Billed To are required.'),
        ),
      );
      return;
    }

    final items = <InvoiceItemData>[];
    for (final item in _items) {
      final description = item.description.text.trim();
      final qty = double.tryParse(item.quantity.text.trim());
      final rate = double.tryParse(
        item.rate.text.replaceAll(',', '').trim(),
      );
      final gst = double.tryParse(item.gst.text.trim()) ?? 0;

      if (description.isEmpty || qty == null || rate == null) {
        continue;
      }

      items.add(
        InvoiceItemData(
          description: description,
          quantity: qty,
          rate: rate,
          gstPercent: gst,
        ),
      );
    }

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add at least one valid invoice item.'),
        ),
      );
      return;
    }

    setState(() => _generating = true);

    try {
      final result = await _service.generateInvoice(
        company: widget.company,
        invoiceNo: _invoiceNo.text.trim(),
        invoiceDate: _invoiceDate,
        billedTo: _billedTo.text.trim(),
        billingAddress: _address.text.trim(),
        items: items,
        purchaseOrderNo: _poNo.text.trim(),
        notes: _notes.text.trim(),
      );

      _recordId = await _history.saveGenerated(
        existingId: _recordId,
        companyId: widget.company['id'].toString(),
        documentType: 'invoice',
        title: 'Invoice ${_invoiceNo.text.trim()}',
        sourceData: {
          'invoice_no': _invoiceNo.text.trim(),
          'invoice_date': _invoiceDate.toIso8601String(),
          'billed_to': _billedTo.text.trim(),
          'billing_address': _address.text.trim(),
          'po_no': _poNo.text.trim(),
          'notes': _notes.text.trim(),
          'items': [
            for (final item in items)
              {
                'description': item.description,
                'quantity': item.quantity,
                'rate': item.rate,
                'gst_percent': item.gstPercent,
              },
          ],
        },
        result: result,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice saved to phone + My Created Documents.')),
      );
      await _openResult(result);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invoice generation failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Invoice')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _invoiceNo,
            decoration: const InputDecoration(labelText: 'Invoice No. *'),
          ),
          const SizedBox(height: 10),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_month_outlined),
            title: const Text('Invoice Date'),
            subtitle: Text(
              DateFormat('dd MMM yyyy').format(_invoiceDate),
            ),
            onTap: () async {
              final selected = await showDatePicker(
                context: context,
                initialDate: _invoiceDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (selected != null && mounted) {
                setState(() => _invoiceDate = selected);
              }
            },
          ),
          TextField(
            controller: _billedTo,
            decoration: const InputDecoration(labelText: 'Billed To *'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _address,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Billing Address'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _poNo,
            decoration:
                const InputDecoration(labelText: 'PO / Reference No.'),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Invoice Items',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _addItem,
                icon: const Icon(Icons.add),
                label: const Text('Add Item'),
              ),
            ],
          ),
          ..._items.asMap().entries.map(
                (entry) => Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Text(
                              'Item ${entry.key + 1}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Spacer(),
                            if (_items.length > 1)
                              IconButton(
                                onPressed: () => _removeItem(entry.key),
                                icon: const Icon(Icons.delete_outline),
                              ),
                          ],
                        ),
                        TextField(
                          controller: entry.value.description,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: entry.value.quantity,
                                keyboardType: TextInputType.number,
                                decoration:
                                    const InputDecoration(labelText: 'Qty'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: entry.value.rate,
                                keyboardType: TextInputType.number,
                                decoration:
                                    const InputDecoration(labelText: 'Rate ₹'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: entry.value.gst,
                                keyboardType: TextInputType.number,
                                decoration:
                                    const InputDecoration(labelText: 'GST %'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          const SizedBox(height: 10),
          TextField(
            controller: _notes,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Notes / Payment Terms',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _generating ? null : _generate,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              _generating
                  ? 'Generating Invoice…'
                  : 'Generate Invoice PDF',
            ),
          ),
        ],
      ),
    );
  }
}

enum LetterTemplate {
  bidLetter,
  certificate,
  declaration,
  authorization,
  nonBlacklisting,
  covering,
}

class LetterMakerScreen extends StatefulWidget {
  const LetterMakerScreen({
    super.key,
    required this.company,
    required this.template,
    this.existing,
  });

  final Map<String, dynamic> company;
  final LetterTemplate template;
  final Map<String, dynamic>? existing;

  @override
  State<LetterMakerScreen> createState() => _LetterMakerScreenState();
}

class _LetterMakerScreenState extends State<LetterMakerScreen> {
  final _service = DocumentMakerPdfService();
  final _history = CreatedDocumentService();
  String? _recordId;

  final _to = TextEditingController();
  final _subject = TextEditingController();
  final _reference = TextEditingController();
  final _place = TextEditingController();
  final _body = TextEditingController();

  bool _generating = false;

  @override
  void initState() {
    super.initState();
    _applyTemplate();
    _hydrateExisting();
  }

  void _hydrateExisting() {
    final existing = widget.existing;
    if (existing == null) return;

    _recordId = existing['id']?.toString();

    final data = existing['source_data'] is Map
        ? Map<String, dynamic>.from(existing['source_data'] as Map)
        : <String, dynamic>{};

    _to.text = data['to']?.toString() ?? '';
    _reference.text = data['reference']?.toString() ?? '';
    _subject.text =
        data['subject']?.toString() ?? _subject.text;
    _place.text = data['place']?.toString() ?? '';
    _body.text = data['body']?.toString() ?? _body.text;
  }

  void _applyTemplate() {
    switch (widget.template) {
      case LetterTemplate.bidLetter:
        _subject.text = 'Submission of Bid';
        _body.text =
            'Sir/Madam,\n\nWe hereby submit our bid against the above tender. '
            'We confirm that the information and documents furnished with the '
            'bid are true and complete. We agree to comply with the terms and '
            'conditions of the tender and remain bound by our bid during the '
            'prescribed validity period.';
        break;
      case LetterTemplate.certificate:
        _subject.text = 'Self-Certification';
        _body.text =
            'This is to certify that the information stated below is true and '
            'correct to the best of our knowledge and belief.\n\n'
            '[Enter certificate details here]\n\n'
            'This certificate is issued by the company for the stated purpose.';
        break;
      case LetterTemplate.declaration:
        _subject.text = 'Declaration / Undertaking';
        _body.text =
            'We hereby declare and undertake that all information and '
            'documents furnished by us are true and correct and that we shall '
            'comply with all applicable tender conditions and statutory '
            'requirements.';
        break;
      case LetterTemplate.authorization:
        _subject.text = 'Authorization Letter';
        _body.text =
            'We hereby authorize [Name / Designation] to sign, submit and '
            'represent our firm in connection with the tender/reference '
            'mentioned above.';
        break;
      case LetterTemplate.nonBlacklisting:
        _subject.text = 'Non-Blacklisting Declaration';
        _body.text =
            'We hereby declare that our firm has not been blacklisted, '
            'debarred or banned from participation in tenders by any '
            'Government Department / PSU, except as specifically disclosed.';
        break;
      case LetterTemplate.covering:
        _subject.text = 'Covering Letter';
        _body.text =
            'Sir/Madam,\n\nPlease find enclosed our documents/submission in '
            'connection with the above reference. We request you to kindly '
            'take the same on record.';
        break;
    }
  }

  @override
  void dispose() {
    _to.dispose();
    _subject.dispose();
    _reference.dispose();
    _place.dispose();
    _body.dispose();
    super.dispose();
  }

  String get _title => switch (widget.template) {
        LetterTemplate.bidLetter => 'Bid Submission Letter',
        LetterTemplate.certificate => 'Company Self-Certificate',
        LetterTemplate.declaration => 'Declaration / Undertaking',
        LetterTemplate.authorization => 'Authorization Letter',
        LetterTemplate.nonBlacklisting => 'Non-Blacklisting Certificate',
        LetterTemplate.covering => 'Covering Letter',
      };

  String get _category => switch (widget.template) {
        LetterTemplate.bidLetter => 'Bid Letters',
        LetterTemplate.certificate => 'Certificates',
        LetterTemplate.declaration => 'Declarations',
        LetterTemplate.authorization => 'Authorization',
        LetterTemplate.nonBlacklisting => 'Certificates',
        LetterTemplate.covering => 'Covering Letters',
      };

  Future<void> _generate() async {
    if (_body.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document content is required.')),
      );
      return;
    }

    setState(() => _generating = true);

    try {
      final result = await _service.generateLetter(
        company: widget.company,
        category: _category,
        documentTitle: _title,
        body: _body.text.trim(),
        to: _to.text.trim(),
        subject: _subject.text.trim(),
        reference: _reference.text.trim(),
        place: _place.text.trim(),
      );

      _recordId = await _history.saveGenerated(
        existingId: _recordId,
        companyId: widget.company['id'].toString(),
        documentType: widget.template.name,
        title: _title,
        sourceData: {
          'template': widget.template.name,
          'to': _to.text.trim(),
          'reference': _reference.text.trim(),
          'subject': _subject.text.trim(),
          'place': _place.text.trim(),
          'body': _body.text.trim(),
        },
        result: result,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$_title saved to phone + My Created Documents.')),
      );

      await showGeneratedPdfPreview(
        context,
        result,
        title: '$_title Preview',
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Document generation failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCertificate =
        widget.template == LetterTemplate.certificate ||
            widget.template == LetterTemplate.nonBlacklisting;

    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isCertificate)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Text(
                'This creates a company-issued self-certificate only. '
                'It does not replace statutory or third-party certificates.',
                style: TextStyle(
                  color: TenderColors.muted,
                  fontSize: 12,
                ),
              ),
            ),
          TextField(
            controller: _to,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'To / Authority / Recipient',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _reference,
            decoration: const InputDecoration(
              labelText: 'Tender / Reference No.',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _subject,
            decoration: const InputDecoration(labelText: 'Subject'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _place,
            decoration: const InputDecoration(labelText: 'Place'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _body,
            minLines: 12,
            maxLines: 25,
            decoration: const InputDecoration(
              labelText: 'Document Content',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _generating ? null : _generate,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            label: Text(
              _generating
                  ? 'Generating…'
                  : 'Generate on Company Letterhead',
            ),
          ),
        ],
      ),
    );
  }
}

class CreatedDocumentsHistoryScreen extends StatefulWidget {
  const CreatedDocumentsHistoryScreen({
    super.key,
    required this.company,
  });

  final Map<String, dynamic> company;

  @override
  State<CreatedDocumentsHistoryScreen> createState() =>
      _CreatedDocumentsHistoryScreenState();
}

class _CreatedDocumentsHistoryScreenState
    extends State<CreatedDocumentsHistoryScreen> {
  final _service = CreatedDocumentService();

  bool _loading = true;
  List<Map<String, dynamic>> _documents = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);

    try {
      _documents = await _service.list(
        widget.company['id'].toString(),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  LetterTemplate _templateFor(Map<String, dynamic> document) {
    final data = document['source_data'] is Map
        ? Map<String, dynamic>.from(
            document['source_data'] as Map,
          )
        : <String, dynamic>{};

    final name =
        data['template']?.toString() ??
        document['document_type']?.toString();

    return LetterTemplate.values.firstWhere(
      (value) => value.name == name,
      orElse: () => LetterTemplate.covering,
    );
  }

  Future<void> _edit(Map<String, dynamic> document) async {
    final type = document['document_type']?.toString();

    if (type == 'invoice') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => InvoiceMakerScreen(
            company: widget.company,
            existing: document,
          ),
        ),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => LetterMakerScreen(
            company: widget.company,
            template: _templateFor(document),
            existing: document,
          ),
        ),
      );
    }

    await _load();
  }

  Future<void> _delete(Map<String, dynamic> document) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Remove from history?'),
        content: const Text(
          'This removes the editable history record. '
          'A PDF already saved on the phone is not deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _service.delete(document['id'].toString());
    await _load();
  }

  String _updated(dynamic raw) {
    final value = DateTime.tryParse(raw?.toString() ?? '');
    if (value == null) return 'Updated recently';

    return 'Updated ${DateFormat('dd MMM yyyy, hh:mm a').format(value.toLocal())}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Created Documents'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? ListView(
                children: const [
                  SizedBox(height: 220),
                  Center(child: CircularProgressIndicator()),
                ],
              )
            : _documents.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(24),
                    children: const [
                      SizedBox(height: 120),
                      Icon(
                        Icons.folder_open_outlined,
                        size: 56,
                        color: TenderColors.muted,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'No created documents yet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Create an invoice, bid letter or certificate. '
                        'Its editable data will appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: TenderColors.muted,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: _documents.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final document = _documents[index];

                      return Card(
                        child: ListTile(
                          onTap: () => _edit(document),
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFEFF7FF),
                            foregroundColor: TenderColors.blue,
                            child: Icon(Icons.edit_document),
                          ),
                          title: Text(
                            document['title']?.toString() ??
                                'Created Document',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          subtitle: Text(
                            '${document['file_name'] ?? 'PDF'}\\n'
                            '${_updated(document['updated_at'])}',
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                _edit(document);
                              } else if (value == 'delete') {
                                _delete(document);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit & Regenerate'),
                              ),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Remove from History'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
