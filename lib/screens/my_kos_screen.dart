import 'package:flutter/material.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/screens/auth_screen.dart';
import 'package:kosfinder/screens/detail_kos_screen.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:kosfinder/widgets/kos_card.dart';
import 'package:provider/provider.dart';

/// Tab Kos Saya untuk pemilik kos: mengarahkan ke login saat belum masuk,
/// serta menampilkan akun, daftar kos milik sendiri, empty state, dan tombol tambah.
class MyKosScreen extends StatefulWidget {
  const MyKosScreen({super.key, this.supabaseError});

  final String? supabaseError;

  @override
  State<MyKosScreen> createState() => _MyKosScreenState();
}

class _MyKosScreenState extends State<MyKosScreen> {
  Future<void> _openKosForm(BuildContext context, {Kos? initialKos}) async {
    context.read<KosProvider>().clearSubmitError();
    final saved = await Navigator.of(context).push<Kos>(
      MaterialPageRoute<Kos>(
        builder: (_) => KosFormScreen(initialKos: initialKos),
      ),
    );
    if (!context.mounted || saved == null) return;

    final actionText = initialKos == null ? 'ditambahkan' : 'diperbarui';
    _showSnackBar(context, 'Kos "${saved.nama}" berhasil $actionText.');
  }

  Future<void> _confirmAndDeleteKos(
    BuildContext context, {
    required Kos kos,
    required String ownerId,
  }) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kos'),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${kos.nama}" secara permanen? Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: theme.colorScheme.error,
              foregroundColor: theme.colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final kosProvider = context.read<KosProvider>();
    final deleted = await kosProvider.deleteKos(id: kos.id, ownerId: ownerId);
    if (!context.mounted) return;

    if (deleted) {
      _showSnackBar(context, 'Kos "${kos.nama}" berhasil dihapus.');
    } else {
      _showSnackBar(
        context,
        kosProvider.submitErrorMessage ?? 'Gagal menghapus data kos.',
      );
    }
  }

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _scheduleClearMyKosIfNeeded(KosProvider kosProvider) {
    if (kosProvider.myKosState == KosViewState.initial &&
        kosProvider.myKosList.isEmpty &&
        kosProvider.myKosErrorMessage == null &&
        kosProvider.loadedOwnerId == null) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!context.read<AuthProvider>().isAuthenticated) {
        context.read<KosProvider>().clearMyKos();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final configError = widget.supabaseError;
    final hasConfigError = configError != null && configError.isNotEmpty;

    return Consumer2<AuthProvider, KosProvider>(
      builder: (context, authProvider, kosProvider, _) {
        final user = authProvider.currentUser;
        final isAuthenticated = !hasConfigError && user != null;

        if (!hasConfigError && user == null) {
          _scheduleClearMyKosIfNeeded(kosProvider);
        }

        return Scaffold(
          appBar: AppBar(title: const Text('Kos Saya')),
          floatingActionButton: isAuthenticated
              ? FloatingActionButton(
                  onPressed: () => _openKosForm(context),
                  tooltip: 'Tambah Kos',
                  child: const Icon(Icons.add),
                )
              : null,
          body: hasConfigError
              ? _MyKosStatusMessage(
                  icon: Icons.cloud_off_outlined,
                  message:
                      'Konfigurasi atau koneksi Supabase belum siap:\n$configError',
                )
              : !isAuthenticated
                  ? _UnauthenticatedView(supabaseError: widget.supabaseError)
                  : _AuthenticatedView(
                      authProvider: authProvider,
                      kosProvider: kosProvider,
                      ownerId: user.id,
                      onAddKos: () => _openKosForm(context),
                      onEditKos: (kos) => _openKosForm(context, initialKos: kos),
                      onDeleteKos: (kos) => _confirmAndDeleteKos(
                        context,
                        kos: kos,
                        ownerId: user.id,
                      ),
                    ),
        );
      },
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

class _AuthenticatedView extends StatefulWidget {
  const _AuthenticatedView({
    required this.authProvider,
    required this.kosProvider,
    required this.ownerId,
    required this.onAddKos,
    required this.onEditKos,
    required this.onDeleteKos,
  });

  final AuthProvider authProvider;
  final KosProvider kosProvider;
  final String ownerId;
  final VoidCallback onAddKos;
  final ValueChanged<Kos> onEditKos;
  final ValueChanged<Kos> onDeleteKos;

  @override
  State<_AuthenticatedView> createState() => _AuthenticatedViewState();
}

class _AuthenticatedViewState extends State<_AuthenticatedView> {
  @override
  void initState() {
    super.initState();
    _scheduleLoadIfNeeded();
  }

  @override
  void didUpdateWidget(covariant _AuthenticatedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ownerId != widget.ownerId) {
      _scheduleLoadIfNeeded(force: true);
    }
  }

  void _scheduleLoadIfNeeded({bool force = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<KosProvider>();
      if (force ||
          provider.loadedOwnerId != widget.ownerId ||
          provider.myKosState == KosViewState.initial) {
        provider.loadMyKos(widget.ownerId);
      }
    });
  }

  Future<void> _handleSignOut() async {
    final ok = await widget.authProvider.signOut();
    if (ok && mounted) {
      context.read<KosProvider>().clearMyKos();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final email = widget.authProvider.currentUser?.email ?? '-';

    return RefreshIndicator(
      onRefresh: () => widget.kosProvider.loadMyKos(widget.ownerId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.authProvider.errorMessage != null) ...[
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
                              widget.authProvider.errorMessage!,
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
                            foregroundColor:
                                theme.colorScheme.onPrimaryContainer,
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
                            onPressed: widget.authProvider.isLoading
                                ? null
                                : _handleSignOut,
                            icon: widget.authProvider.isLoading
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
                  const SizedBox(height: 20),
                  Text(
                    'Daftar Kos Saya',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildMyKosSection(context),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyKosSection(BuildContext context) {
    final kosProvider = widget.kosProvider;

    switch (kosProvider.myKosState) {
      case KosViewState.initial:
      case KosViewState.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Center(child: CircularProgressIndicator()),
        );
      case KosViewState.error:
        return _MyKosStatusMessage(
          icon: Icons.cloud_off_outlined,
          message:
              kosProvider.myKosErrorMessage ?? 'Gagal memuat daftar kos Anda.',
          actionLabel: 'Coba Lagi',
          onAction: () => kosProvider.loadMyKos(widget.ownerId),
        );
      case KosViewState.empty:
        return _MyKosStatusMessage(
          icon: Icons.storefront_outlined,
          message:
              'Belum ada kos milik Anda. Tambahkan kos pertama Anda agar tampil bagi pencari.',
          actionLabel: 'Tambah Kos',
          actionIcon: Icons.add,
          onAction: widget.onAddKos,
        );
      case KosViewState.data:
        final theme = Theme.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < kosProvider.myKosList.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  KosCard(
                    kos: kosProvider.myKosList[i],
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DetailKosScreen(
                            kosId: kosProvider.myKosList[i].id,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        onPressed: kosProvider.isSubmitting
                            ? null
                            : () => widget.onEditKos(kosProvider.myKosList[i]),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Ubah'),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.colorScheme.error,
                        ),
                        onPressed: kosProvider.isSubmitting
                            ? null
                            : () =>
                                widget.onDeleteKos(kosProvider.myKosList[i]),
                        icon: kosProvider.deletingKosId ==
                                kosProvider.myKosList[i].id
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Hapus'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ],
        );
    }
  }
}

class _MyKosStatusMessage extends StatelessWidget {
  const _MyKosStatusMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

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
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              if (actionIcon != null)
                FilledButton.icon(
                  onPressed: onAction,
                  icon: Icon(actionIcon),
                  label: Text(actionLabel!),
                )
              else
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
