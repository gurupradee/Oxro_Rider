import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'data/demo_partner_repository.dart';
import 'data/http_partner_repository.dart';
import 'oxro_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Optional. Only the COD payment flow needs Supabase; keep it off when no
  // project is configured so the offline demo continues to work unchanged.
  const supabaseUrl = String.fromEnvironment('OXRO_SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('OXRO_SUPABASE_ANON_KEY');
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  }

  // Set OXRO_API_BASE_URL (e.g. http://10.0.2.2:3000/api) to use the
  // Node.js/Express backend. Without it the app stays in offline demo mode.
  const apiBaseUrl = String.fromEnvironment('OXRO_API_BASE_URL');
  final repository = apiBaseUrl.isEmpty
      ? DemoPartnerRepository()
      : HttpPartnerRepository(baseUrl: apiBaseUrl);

  runApp(OxroPartnerApp(repository: repository));
}
