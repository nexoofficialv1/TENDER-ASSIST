import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import '../theme.dart';

class TrialAuthScreen extends StatefulWidget {
  const TrialAuthScreen({super.key});

  @override
  State<TrialAuthScreen> createState() => _TrialAuthScreenState();
}

class _TrialAuthScreenState extends State<TrialAuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _signUpMode = true;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || password.length < 6) {
      setState(() => _message = 'Enter a valid email and a password of at least 6 characters.');
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (_signUpMode) {
        final response = await supabase.auth.signUp(email: email, password: password);
        if (response.session == null && mounted) {
          setState(() => _message = 'Account created. Confirm your email, then sign in. Your 14-day trial is linked to this account.');
        }
      } else {
        await supabase.auth.signInWithPassword(email: email, password: password);
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _message = e.message);
    } catch (e) {
      if (mounted) setState(() => _message = 'Could not continue. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
          children: [
            Center(
              child: Image.asset(
                'assets/brand/tender_assist_logo.png',
                width: 210,
                height: 92,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF083B8F), Color(0xFF075077)],
                ),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.workspace_premium_outlined, color: Color(0xFF39DDD1)),
                      SizedBox(width: 8),
                      Text('14 Days Full Access', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                    ],
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Tender Radar, document readiness, eligibility matching, Can I Apply?, and bid preparation — সব feature ১৪ দিন পুরো ব্যবহার করুন।',
                    style: TextStyle(color: Color(0xFFDCEAFF), height: 1.45),
                  ),
                  SizedBox(height: 12),
                  Text('No feature lock during trial', style: TextStyle(color: Color(0xFF39DDD1), fontWeight: FontWeight.w800)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _signUpMode ? 'Start Free Trial' : 'Sign In',
              style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: TenderColors.ink),
            ),
            const SizedBox(height: 7),
            Text(
              _signUpMode
                  ? 'Create one account. Trial time is controlled by the server and does not reset after reinstall.'
                  : 'Use the account that already has your trial or subscription.',
              style: const TextStyle(color: TenderColors.muted, height: 1.4),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 11),
            TextField(
              controller: _password,
              obscureText: true,
              onSubmitted: (_) { if (!_busy) _submit(); },
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            if (_message != null) ...[
              const SizedBox(height: 12),
              Text(_message!, style: const TextStyle(color: TenderColors.muted, height: 1.35)),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _busy ? null : _submit,
              icon: Icon(_signUpMode ? Icons.rocket_launch_outlined : Icons.login),
              label: Text(_busy ? 'Please wait…' : (_signUpMode ? 'Start 14-Day Free Trial' : 'Sign In')),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : () => setState(() {
                _signUpMode = !_signUpMode;
                _message = null;
              }),
              child: Text(_signUpMode ? 'Already have an account? Sign In' : 'New user? Start Free Trial'),
            ),
            const SizedBox(height: 12),
            const Text(
              'After the 14-day trial ends, an active Tender Assist subscription will be required for premium use.',
              textAlign: TextAlign.center,
              style: TextStyle(color: TenderColors.muted, fontSize: 12, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
