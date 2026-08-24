import 'package:flutter/material.dart';

import '../theme.dart';

class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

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
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          const Text('My Documents', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
          const SizedBox(height: 7),
          const Text('Tender Assist প্রথমে common documents সাজেস্ট করবে, পরে প্রতিটি tender-এর exact requirement অনুযায়ী checklist বদলাবে.', style: TextStyle(color: TenderColors.muted, height: 1.4)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: TenderColors.line)),
            child: const Row(children: [CircleAvatar(backgroundColor: Color(0xFFE8FBF9), child: Icon(Icons.fact_check_outlined, color: TenderColors.teal)), SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Document Readiness: 0%', style: TextStyle(fontWeight: FontWeight.w900)), SizedBox(height: 3), Text('Upload & verification will activate after company profile setup.', style: TextStyle(fontSize: 12, color: TenderColors.muted))]))]),
          ),
          const SizedBox(height: 16),
          ...docs.map((item) => Card(
                child: ListTile(
                  leading: const Icon(Icons.description_outlined, color: TenderColors.blue),
                  title: Text(item.$1, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text(item.$2),
                  trailing: const Chip(label: Text('Pending', style: TextStyle(fontSize: 10))),
                ),
              )),
        ],
      ),
    );
  }
}
