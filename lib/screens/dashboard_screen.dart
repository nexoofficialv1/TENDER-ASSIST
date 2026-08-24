import 'package:flutter/material.dart';

import '../models/tender.dart';
import '../services/tender_service.dart';
import '../theme.dart';
import '../widgets/metric_card.dart';
import '../widgets/tender_card.dart';
import 'tender_detail_screen.dart';
import 'eligibility_screen.dart';
import 'document_maker_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.onOpenTab});

  final ValueChanged<int>? onOpenTab;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _service = TenderService();
  late Future<List<Tender>> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.fetchActive();
  }

  Future<void> _refresh() async {
    setState(() => _future = _service.fetchActive());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<Tender>>(
          future: _future,
          builder: (context, snapshot) {
            final tenders = snapshot.data ?? const <Tender>[];
            final now = DateTime.now();
            final closingSoon = tenders.where((t) {
              final d = t.submissionDeadline;
              if (d == null) return false;
              final days = d.difference(now).inHours / 24;
              return days >= 0 && days <= 3;
            }).length;

            return ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Image.asset('assets/brand/tender_assist_logo.png', width: 150, height: 62, fit: BoxFit.contain),
                          const Spacer(),
                          IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tender reminders will appear here.'))), icon: const Icon(Icons.notifications_none_rounded)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Row(
                        children: [
                          Icon(Icons.location_on, color: TenderColors.blue, size: 21),
                          SizedBox(width: 6),
                          Text('Kalna • Nearby Tenders', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        readOnly: true,
                        onTap: () => widget.onOpenTab?.call(1),
                        decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search tenders by keyword, department...'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 128,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    children: [
                      MetricCard(icon: Icons.location_on_outlined, value: '${tenders.length}', label: 'Nearby\nTenders', color: TenderColors.blue, onTap: () => widget.onOpenTab?.call(1)),
                      const SizedBox(width: 10),
                      MetricCard(icon: Icons.auto_awesome, value: '0', label: 'Eligible\nfor You', color: TenderColors.teal, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EligibilityScreen()))),
                      const SizedBox(width: 10),
                      MetricCard(icon: Icons.schedule, value: '$closingSoon', label: 'Closing\nSoon', color: TenderColors.orange, onTap: () => widget.onOpenTab?.call(1)),
                      const SizedBox(width: 10),
                      MetricCard(icon: Icons.assignment_outlined, value: '0', label: 'My\nBids', color: const Color(0xFF5B58D9), onTap: () => widget.onOpenTab?.call(3)),
                      const SizedBox(width: 10),
                      MetricCard(icon: Icons.folder_copy_outlined, value: '0%', label: 'Document\nReadiness', color: const Color(0xFF20B77E), onTap: () => widget.onOpenTab?.call(2)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _RadarCard(active: tenders.length),
                const SizedBox(height: 18),
                _EligibilitySetupCard(onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const EligibilityScreen()))),
                const SizedBox(height: 14),
                _DocumentMakerCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DocumentMakerScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const Text('Live Tenders', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      TextButton(onPressed: () => widget.onOpenTab?.call(1), child: const Text('View all')),
                    ],
                  ),
                ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
                else if (snapshot.hasError)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: _EmptyState(title: 'Tender feed unavailable', message: snapshot.error.toString()),
                  )
                else if (tenders.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: _EmptyState(title: 'No live tenders imported yet', message: 'Backend is connected. Tender Collector will populate this feed.'),
                  )
                else
                  ...tenders.take(6).map(
                        (t) => Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 11),
                          child: TenderCard(
                            tender: t,
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => TenderDetailScreen(tender: t))),
                          ),
                        ),
                      ),
                const SizedBox(height: 24),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RadarCard extends StatelessWidget {
  const _RadarCard({required this.active});
  final int active;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(colors: [Color(0xFF083B8F), Color(0xFF06276C), Color(0xFF075077)]),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Tender Radar', style: TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.w800)),
                const SizedBox(height: 5),
                const Text('Nearby tender discovery and location matching.', style: TextStyle(color: Color(0xFFD6E7FF), height: 1.3)),
                const SizedBox(height: 18),
                Text('$active Active Tenders', style: const TextStyle(color: Color(0xFF36D2C7), fontSize: 25, fontWeight: FontWeight.w900)),
                const Text('Around You', style: TextStyle(color: Colors.white, fontSize: 16)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.radar, size: 86, color: Color(0xFF39DDD1)),
        ],
      ),
    );
  }
}

class _EligibilitySetupCard extends StatelessWidget {
  const _EligibilitySetupCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF1FAFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD8ECFA)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [Icon(Icons.verified_user_outlined, color: TenderColors.teal), SizedBox(width: 8), Text('Can I Apply?', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: TenderColors.navy))]),
          SizedBox(height: 8),
          Text('Company profile ও documents verify হওয়ার পর Tender Assist eligible tender গুলো আলাদা করে mark করবে এবং missing documents জানাবে.', style: TextStyle(height: 1.45, color: TenderColors.muted)),
        ],
      ),
    ),
    );
  }
}


class _DocumentMakerCard extends StatelessWidget {
  const _DocumentMakerCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7EA),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFF1D9A9)),
        ),
        child: const Row(
          children: [
            CircleAvatar(
              backgroundColor: Color(0xFFFFE6B6),
              foregroundColor: TenderColors.orange,
              child: Icon(Icons.edit_document),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Document Maker',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: TenderColors.navy,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Invoice • Bid Letter • Certificate • Declaration',
                    style: TextStyle(
                      color: TenderColors.muted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(border: Border.all(color: const Color(0xFFBFD0E5)), borderRadius: BorderRadius.circular(18), color: Colors.white),
      child: Column(children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 6), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: TenderColors.muted))]),
    );
  }
}
