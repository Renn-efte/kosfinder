import 'package:flutter/material.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/screens/auth_screen.dart';
import 'package:provider/provider.dart';

/// Tab Kos Saya untuk pemilik kos: mengarahkan ke login saat belum masuk
/// dan menampilkan status akun serta aksi keluar saat sudah masuk.
class MyKosScreen extends StatelessWidget {
  const MyKosScreen({super.key, this.supabaseError});

  final String? supabaseError;

  @override
  Widget build(BuildContext context) {
    final configError = supabaseError;
    final hasConfigError = configError != null && configError.isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Kos Saya')),
      body: hasConfigError
          ? _MyKosStatusMessage(
              icon: Icons.cloud_off_outlined,
              message:
                  'Konfigurasi atau koneksi Supabase belum siap:\n$configError',
            )
          : Consumer<AuthProvider>(
              builder: (context, authProvider, _) {
                if (!authProvider.isAuthenticated) {
                  return _UnauthenticatedView(supabaseError: supabaseError);
                }

                return _AuthenticatedView(authProvider: authProvider);
              },
            ),
    );
  }
}

class _UnauthenticatedView extends StatelessWidget {
  const _UnauthenticatedView({this.supabaseError});

  final String? supabaseError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 56,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Masuk sebagai Pemilik Kos',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Silakan masuk atau daftar akun pemilik untuk mengelola daftar kos dan ketersediaan kamar Anda.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  context.read<AuthProvider>().clearError();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AuthScreen(supabaseError: supabaseError),
                    ),
                  );
                },
                icon: const Icon(Icons.login),
                label: const Text('Masuk / Daftar Pemilik'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthenticatedView extends StatelessWidget {
  const _AuthenticatedView({required this.authProvider});

  final AuthProvider authProvider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = authProvider.currentUser?.email ?? '-';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (authProvider.errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            authProvider.errorMessage!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          foregroundColor: theme.colorScheme.onPrimaryContainer,
                          child: const Icon(Icons.person_outline),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Akun Pemilik Aktif',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        OutlinedButton.icon(
                          onPressed: authProvider.isLoading
                              ? null
                              : () => authProvider.signOut(),
                          icon: authProvider.isLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.logout),
                          label: const Text('Logout'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _MyKosStatusMessage(
                  icon: Icons.storefront_outlined,
                  message:
                      'Sesi pemilik aktif. Daftar kos milik Anda akan ditampilkan pada tahap berikutnya.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MyKosStatusMessage extends StatelessWidget {
  const _MyKosStatusMessage({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
