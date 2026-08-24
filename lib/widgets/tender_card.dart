import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/tender.dart';
import '../theme.dart';

class TenderCard extends StatelessWidget {
  const TenderCard({super.key, required this.tender, this.onTap});

  final Tender tender;
  final VoidCallback? onTap;

  String _money(double? value) {
    if (value == null) return 'Not stated';
    if (value >= 10000000) return '₹ ${(value / 10000000).toStringAsFixed(2)} Cr';
    if (value >= 100000) return '₹ ${(value / 100000).toStringAsFixed(2)} L';
    return '₹ ${NumberFormat.decimalPattern('en_IN').format(value)}';
  }

  @override
  Widget build(BuildContext context) {
    final deadline = tender.submissionDeadline;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: TenderColors.blue.withValues(alpha: .08),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.account_balance_outlined, color: TenderColors.blue),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tender.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        const SizedBox(height: 4),
                        Text(tender.department ?? tender.organisation ?? 'Department not stated', style: const TextStyle(color: TenderColors.blue, fontSize: 12)),
                      ],
                    ),
                  ),
                  const Icon(Icons.bookmark_border, size: 21),
                ],
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(child: _Meta(label: 'Tender Value', value: _money(tender.estimatedValue))),
                  Expanded(child: _Meta(label: 'Closing', value: deadline == null ? 'Not stated' : DateFormat('dd MMM yyyy').format(deadline.toLocal()), accent: deadline != null)),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 16, color: TenderColors.muted),
                  const SizedBox(width: 4),
                  Expanded(child: Text(tender.locationText ?? tender.district ?? 'Location not stated', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: TenderColors.muted))),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: const Color(0xFFF1F5FA), borderRadius: BorderRadius.circular(20)),
                    child: const Text('Check eligibility', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: TenderColors.navy)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.label, required this.value, this.accent = false});
  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: TenderColors.muted)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accent ? TenderColors.orange : TenderColors.ink)),
      ],
    );
  }
}
