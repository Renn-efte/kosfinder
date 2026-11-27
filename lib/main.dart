import 'package:flutter/material.dart';
import 'package:kosfinder/config/supabase_config.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/main_shell.dart';
import 'package:provider/provider.dart';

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
  const KosFinderApp({
    super.key,
    this.supabaseError,
    this.kosProvider,
  });

  final String? supabaseError;
  final KosProvider? kosProvider;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'KosFinder',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: MainShell(supabaseError: supabaseError),
    );

    if (kosProvider != null) {
      return ChangeNotifierProvider<KosProvider>.value(
        value: kosProvider!,
        child: app,
      );
    }

    return ChangeNotifierProvider<KosProvider>(
      create: (_) => KosProvider(KosRepository()),
      child: app,
    );
  }
}
