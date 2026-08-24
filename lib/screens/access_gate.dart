import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import '../models/entitlement.dart';
import '../services/entitlement_service.dart';
import '../theme.dart';
import 'app_shell.dart';
import 'subscription_screen.dart';
import 'trial_auth_screen.dart';

class AccessGate extends StatefulWidget {
  const AccessGate({super.key});

  @override
  State<AccessGate> createState() => _AccessGateState();
}

class _AccessGateState extends State<AccessGate> {
  final _service = EntitlementService();
  StreamSubscription<AuthState>? _authSub;
  Entitlement? _entitlement;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _authSub = supabase.auth.onAuthStateChange.listen((_) => _reload());
    _reload();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    final user = supabase.auth.currentUser;
    if (user == null) {
      setState(() {
        _entitlement = null;
        _error = null;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final value = await _service.fetchMyEntitlement();
      if (mounted) setState(() => _entitlement = value);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (supabase.auth.currentUser == null) return const TrialAuthScreen();

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null || _entitlement == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_outlined, size: 48, color: TenderColors.orange),
                  const SizedBox(height: 14),
                  const Text('Could not verify access', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 8),
                  const Text('Tender Assist requires a server entitlement check for trial/subscription security.', textAlign: TextAlign.center, style: TextStyle(color: TenderColors.muted)),
                  const SizedBox(height: 16),
                  FilledButton.icon(onPressed: _reload, icon: const Icon(Icons.refresh), label: const Text('Try Again')),
                  TextButton(onPressed: () => supabase.auth.signOut(), child: const Text('Sign Out')),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final entitlement = _entitlement!;
    if (!entitlement.hasFullAccess) {
      return SubscriptionScreen(entitlement: entitlement, onRefresh: _reload);
    }

    if (!entitlement.isTrial) return const AppShell();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            color: const Color(0xFFE8FBF9),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.workspace_premium_outlined, size: 17, color: TenderColors.teal),
                const SizedBox(width: 7),
                Text(
                  'Full Free Trial • ${entitlement.trialDaysRemaining} day${entitlement.trialDaysRemaining == 1 ? '' : 's'} left',
                  style: const TextStyle(color: Color(0xFF087F79), fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: const AppShell(),
            ),
          ),
        ],
      ),
    );
  }
}
