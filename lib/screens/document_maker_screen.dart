import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../services/document_maker_pdf_service.dart';
import '../theme.dart';
import 'company_branding_screen.dart';
import 'company_profile_screen.dart';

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
  });

  final Map<String, dynamic> company;

  @override
  State<InvoiceMakerScreen> createState() => _InvoiceMakerScreenState();
}

class _InvoiceMakerScreenState extends State<InvoiceMakerScreen> {
  final _service = DocumentMakerPdfService();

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
    final raw = result['local_uri']?.toString() ??
        result['local_path']?.toString();
    if (raw == null || raw.isEmpty) return;

    final uri = raw.startsWith('content://') || raw.startsWith('file://')
        ? Uri.tryParse(raw)
        : Uri.file(raw);

    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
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

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice saved to phone.')),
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
  });

  final Map<String, dynamic> company;
  final LetterTemplate template;

  @override
  State<LetterMakerScreen> createState() => _LetterMakerScreenState();
}

class _LetterMakerScreenState extends State<LetterMakerScreen> {
  final _service = DocumentMakerPdfService();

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

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$_title saved to phone.')),
      );

      final raw = result['local_uri']?.toString() ??
          result['local_path']?.toString();

      if (raw != null && raw.isNotEmpty) {
        final uri =
            raw.startsWith('content://') || raw.startsWith('file://')
                ? Uri.tryParse(raw)
                : Uri.file(raw);

        if (uri != null) {
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        }
      }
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