import 'package:flutter/material.dart';
import 'package:kosfinder/config/supabase_config.dart';
import 'package:kosfinder/screens/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? supabaseError;
  try {
    await SupabaseConfig.initialize();
  } catch (error) {
    supabaseError = error.toString();
  }

  runApp(KosFinderApp(supabaseError: supabaseError));
}

/// Widget root aplikasi KosFinder.
class KosFinderApp extends StatelessWidget {
  const KosFinderApp({super.key, this.supabaseError});

  final String? supabaseError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KosFinder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: MainShell(supabaseError: supabaseError),
    );
  }
}
