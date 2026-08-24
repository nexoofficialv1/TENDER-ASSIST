import 'package:flutter/material.dart';

import '../models/tender.dart';
import '../services/tender_service.dart';
import '../widgets/tender_card.dart';
import 'tender_detail_screen.dart';

class TendersScreen extends StatefulWidget {
  const TendersScreen({super.key});

  @override
  State<TendersScreen> createState() => _TendersScreenState();
}

class _TendersScreenState extends State<TendersScreen> {
  final _service = TenderService();
  late Future<List<Tender>> _future = _service.fetchActive(limit: 100);
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Find Tenders', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Title, department, district...'),
                ),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<Tender>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError) return Center(child: Text('Unable to load tenders: ${snapshot.error}'));
                final all = snapshot.data ?? const <Tender>[];
                final filtered = all.where((t) {
                  if (_query.isEmpty) return true;
                  final haystack = '${t.title} ${t.department ?? ''} ${t.organisation ?? ''} ${t.district ?? ''} ${t.locationText ?? ''}'.toLowerCase();
                  return haystack.contains(_query);
                }).toList();
                if (filtered.isEmpty) return const Center(child: Text('No matching active tenders.'));
                return RefreshIndicator(
                  onRefresh: () async {
                    setState(() => _future = _service.fetchActive(limit: 100));
                    await _future;
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final tender = filtered[index];
                      return TenderCard(tender: tender, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TenderDetailScreen(tender: tender))));
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
