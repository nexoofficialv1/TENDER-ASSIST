import 'package:flutter/material.dart';

import '../main.dart';
import '../theme.dart';
import 'bid_document_screen.dart';

class MyBidsScreen extends StatefulWidget {
  const MyBidsScreen({super.key});

  @override
  State<MyBidsScreen> createState() => _MyBidsScreenState();
}

class _MyBidsScreenState extends State<MyBidsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final rows = await supabase
          .from('bid_workspaces')
          .select(
            'id,tender_id,status,overall_progress,created_at,updated_at,'
            'tenders(title,department)',
          )
          .order('updated_at', ascending: false);
      _rows = rows.map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bid workspace load failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'My Bids',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Eligible tender-এর technical + financial bid preparation sequence এখানে থাকবে.',
              style: TextStyle(color: TenderColors.muted),
            ),
            const SizedBox(height: 18),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_rows.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Icon(
                        Icons.assignment_outlined,
                        size: 42,
                        color: TenderColors.blue,
                      ),
                      SizedBox(height: 10),
                      Text(
                        'No Bid Workspace yet',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      SizedBox(height: 5),
                      Text(
                        'Open an eligible tender → Check Eligibility → Prepare My Bid.',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else
              ..._rows.map((row) {
                final tender = row['tenders'];
                final title = tender is Map
                    ? (tender['title'] ?? 'Tender').toString()
                    : 'Tender';
                final progress =
                    (num.tryParse('${row['overall_progress'] ?? 0}') ?? 0)
                        .toDouble();
                return Card(
                  child: ListTile(
                    onTap: () => Navigator.of(context)
                        .push(
                          MaterialPageRoute(
                            builder: (_) => BidSequenceScreen(
                              workspaceId: row['id'].toString(),
                              title: title,
                            ),
                          ),
                        )
                        .then((_) => _load()),
                    leading: const CircleAvatar(
                      child: Icon(Icons.account_tree_outlined),
                    ),
                    title: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${row['status']} • ${progress.toStringAsFixed(0)}% ready',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class BidSequenceScreen extends StatefulWidget {
  const BidSequenceScreen({
    super.key,
    required this.workspaceId,
    required this.title,
  });

  final String workspaceId;
  final String title;

  @override
  State<BidSequenceScreen> createState() => _BidSequenceScreenState();
}

class _BidSequenceScreenState extends State<BidSequenceScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _steps = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) setState(() => _loading = true);
    try {
      final rows = await supabase
          .from('bid_steps')
          .select('id,sequence_no,title,instructions,status,due_at')
          .eq('workspace_id', widget.workspaceId)
          .order('sequence_no');
      _steps = rows.map((e) => Map<String, dynamic>.from(e)).toList();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(Map<String, dynamic> step) async {
    final current = step['status']?.toString() ?? 'pending';
    final next = current == 'done' ? 'pending' : 'done';
    try {
      await supabase
          .from('bid_steps')
          .update({'status': next})
          .eq('id', step['id']);

      final updated = _steps
          .map((e) => e['id'] == step['id'] ? {...e, 'status': next} : e)
          .toList();
      final active =
          updated.where((e) => e['status'] != 'not_applicable').toList();
      final done = active.where((e) => e['status'] == 'done').length;
      final progress = active.isEmpty ? 0 : (done / active.length * 100);

      await supabase
          .from('bid_workspaces')
          .update({'overall_progress': progress})
          .eq('id', widget.workspaceId);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update bid step: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _steps.where((e) => e['status'] == 'done').length;
    final progress = _steps.isEmpty ? 0 : (done / _steps.length * 100).round();

    return Scaffold(
      appBar: AppBar(title: const Text('Bid Sequence')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          Text(
            'BID PREPARATION — $progress% READY',
            style: const TextStyle(
              color: TenderColors.teal,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BidDocumentCenterScreen(
                  workspaceId: widget.workspaceId,
                  title: widget.title,
                ),
              ),
            ),
            icon: const Icon(Icons.folder_copy_outlined),
            label: const Text('View / Generate Bid Documents'),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_steps.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No bid sequence steps were generated yet.'),
              ),
            )
          else
            ..._steps.map((step) {
              final done = step['status'] == 'done';
              return Card(
                child: ListTile(
                  onTap: () => _toggle(step),
                  leading: CircleAvatar(
                    child: Text('${step['sequence_no']}'),
                  ),
                  title: Text(
                    step['title']?.toString() ?? 'Step',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${step['instructions'] ?? ''}\nTap to mark ${done ? 'Pending' : 'Done'}',
                  ),
                  isThreeLine: true,
                  trailing: Icon(
                    done
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: done ? TenderColors.teal : TenderColors.muted,
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
