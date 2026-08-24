import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/tender.dart';
import '../theme.dart';

class TenderDetailScreen extends StatelessWidget {
  const TenderDetailScreen({super.key, required this.tender});
  final Tender tender;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tender Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(tender.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 7),
          Text(tender.department ?? tender.organisation ?? 'Department not stated', style: const TextStyle(color: TenderColors.blue, fontWeight: FontWeight.w700)),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 24,
                runSpacing: 16,
                children: [
                  _Info(label: 'Location', value: tender.locationText ?? tender.district ?? 'Not stated'),
                  _Info(label: 'Category', value: tender.category ?? 'Not stated'),
                  _Info(label: 'Closing', value: tender.submissionDeadline == null ? 'Not stated' : DateFormat('dd MMM yyyy, hh:mm a').format(tender.submissionDeadline!.toLocal())),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: const Color(0xFFEFFBFA), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFCDEEEB))),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Can I Apply?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: TenderColors.navy)),
                SizedBox(height: 7),
                Text('Sign in, create your company profile and upload documents. Eligibility Engine will compare this tender requirement-by-requirement.'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: tender.officialUrl == null
                ? null
                : () async {
                    final uri = Uri.tryParse(tender.officialUrl!);
                    if (uri != null) await launchUrl(uri, mode: LaunchMode.externalApplication);
                  },
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open Official Tender'),
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 140, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(fontSize: 11, color: TenderColors.muted)), const SizedBox(height: 3), Text(value, style: const TextStyle(fontWeight: FontWeight.w800))]));
  }
}
