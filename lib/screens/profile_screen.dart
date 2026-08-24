import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../main.dart';
import '../theme.dart';
import 'company_profile_screen.dart';
import 'eligibility_screen.dart';
import 'document_maker_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.onOpenTab});

  final ValueChanged<int>? onOpenTab;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await supabase.auth.signInWithPassword(
        email: _email.text.trim(),
        password: _password.text,
      );
      setState(() {});
    } on AuthException catch (e) {
      setState(() => _message = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signUp() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await supabase.auth.signUp(
        email: _email.text.trim(),
        password: _password.text,
      );
      setState(
        () => _message =
            'Account created. Email confirmation may be required before sign in.',
      );
    } on AuthException catch (e) {
      setState(() => _message = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Profile',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          if (user == null) ...[
            const Text(
              'Sign in to create company profile, upload documents and unlock eligibility matching.',
              style: TextStyle(color: TenderColors.muted, height: 1.4),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _message!,
                  style: const TextStyle(color: TenderColors.muted),
                ),
              ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _busy ? null : _signIn,
              child: Text(_busy ? 'Please wait…' : 'Sign In'),
            ),
            TextButton(
              onPressed: _busy ? null : _signUp,
              child: const Text('Create Account'),
            ),
          ] else ...[
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(user.email ?? 'Signed in'),
                subtitle: const Text('Supabase authenticated'),
              ),
            ),
            const SizedBox(height: 16),
            _RoadmapTile(
              icon: Icons.business_outlined,
              title: 'Company Profile',
              subtitle:
                  'Legal name, PAN, GSTIN, Udyam, work categories, DSC',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CompanyProfileScreen()),
              ),
            ),
            _RoadmapTile(
              icon: Icons.folder_copy_outlined,
              title: 'Verified Document Vault',
              subtitle: 'Upload, classify, validate and track expiry',
              onTap: () => widget.onOpenTab?.call(2),
            ),
            _RoadmapTile(
              icon: Icons.verified_outlined,
              title: 'Eligibility Matching',
              subtitle: 'Eligible / Conditional / Not Eligible with reasons',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EligibilityScreen()),
              ),
            ),
            _RoadmapTile(
              icon: Icons.account_tree_outlined,
              title: 'Bid Sequence',
              subtitle: 'Technical + financial bid preparation steps',
              onTap: () => widget.onOpenTab?.call(3),
            ),
            _RoadmapTile(
              icon: Icons.edit_document,
              title: 'Document Maker',
              subtitle: 'Invoice, Bid Letter, Certificate, Declaration',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const DocumentMakerScreen(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () async {
                await supabase.auth.signOut();
                if (mounted) setState(() {});
              },
              child: const Text('Sign Out'),
            ),
          ],
        ],
      ),
    );
  }
}

class _RoadmapTile extends StatelessWidget {
  const _RoadmapTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: TenderColors.blue),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
