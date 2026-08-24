import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/access_gate.dart';
import 'theme.dart';

const _defaultSupabaseUrl = 'https://rjkbgqsvxxeucykzdiyq.supabase.co';
const _defaultSupabaseKey = 'sb_publishable_Hdf8yW3BpBxNnBfEOG1YSQ_z5cFEE2t';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const url = String.fromEnvironment('SUPABASE_URL', defaultValue: _defaultSupabaseUrl);
  const key = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: _defaultSupabaseKey,
  );
  await Supabase.initialize(url: url, publishableKey: key);
  runApp(const TenderAssistApp());
}

final supabase = Supabase.instance.client;

class TenderAssistApp extends StatelessWidget {
  const TenderAssistApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tender Assist',
      theme: TenderTheme.light,
      home: const AccessGate(),
    );
  }
}
