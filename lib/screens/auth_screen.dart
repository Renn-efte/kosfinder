import 'package:flutter/material.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:provider/provider.dart';

/// Mode formulir autentikasi pemilik kos.
enum AuthFormMode { signIn, signUp }

/// Layar masuk dan daftar akun pemilik kos menggunakan email dan password.
class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    this.initialMode = AuthFormMode.signIn,
    this.supabaseError,
    this.onAuthSuccess,
  });

  final AuthFormMode initialMode;
  final String? supabaseError;
  final VoidCallback? onAuthSuccess;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  late AuthFormMode _mode;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _isSignUp => _mode == AuthFormMode.signUp;

  void _switchMode(AuthFormMode newMode) {
    if (_mode == newMode) return;
    context.read<AuthProvider>().clearError();
    setState(() {
      _mode = newMode;
    });
  }

  String? _validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi.';
    }
    final emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailPattern.hasMatch(trimmed)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Password wajib diisi.';
    }
    if (text.length < 6) {
      return 'Password minimal 6 karakter.';
    }
    return null;
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final success = _isSignUp
        ? await authProvider.signUp(email: email, password: password)
        : await authProvider.signIn(email: email, password: password);

    if (!mounted || !success) return;

    widget.onAuthSuccess?.call();
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final configError = widget.supabaseError;
    final hasConfigError = configError != null && configError.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isSignUp ? 'Daftar Pemilik' : 'Masuk Pemilik'),
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 56,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _isSignUp
                            ? 'Buat Akun Pemilik Kos'
                            : 'Masuk ke Akun Pemilik',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isSignUp
                            ? 'Akun langsung aktif tanpa konfirmasi email untuk mengelola data kos Anda.'
                            : 'Kelola daftar kos dan ketersediaan kamar Anda.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      SegmentedButton<AuthFormMode>(
                        segments: const [
                          ButtonSegment<AuthFormMode>(
                            value: AuthFormMode.signIn,
                            label: Text('Masuk'),
                            icon: Icon(Icons.login),
                          ),
                          ButtonSegment<AuthFormMode>(
                            value: AuthFormMode.signUp,
                            label: Text('Daftar'),
                            icon: Icon(Icons.person_add_outlined),
                          ),
                        ],
                        selected: {_mode},
                        onSelectionChanged: authProvider.isLoading
                            ? null
                            : (selection) => _switchMode(selection.first),
                      ),
                      const SizedBox(height: 20),
                      if (hasConfigError) ...[
                        _AuthErrorBanner(
                          message:
                              'Konfigurasi atau koneksi Supabase belum siap:\n$configError',
                        ),
                        const SizedBox(height: 16),
                      ] else if (authProvider.errorMessage != null) ...[
                        _AuthErrorBanner(message: authProvider.errorMessage!),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _emailController,
                        enabled: !authProvider.isLoading && !hasConfigError,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          hintText: 'pemilik@contoh.com',
                          prefixIcon: Icon(Icons.email_outlined),
                          border: OutlineInputBorder(),
                        ),
                        validator: _validateEmail,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        enabled: !authProvider.isLoading && !hasConfigError,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onFieldSubmitted: (_) {
                          if (!authProvider.isLoading && !hasConfigError) {
                            _submit();
                          }
                        },
                        decoration: InputDecoration(
                          labelText: 'Password',
                          hintText: 'Minimal 6 karakter',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Tampilkan password'
                                : 'Sembunyikan password',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: _validatePassword,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: (authProvider.isLoading || hasConfigError)
                            ? null
                            : _submit,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: authProvider.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(_isSignUp ? 'Daftar' : 'Masuk'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AuthErrorBanner extends StatelessWidget {
  const _AuthErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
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
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
