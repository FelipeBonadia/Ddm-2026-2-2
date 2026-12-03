import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n_ext.dart';
import '../providers/auth_provider.dart';
import '../providers/settings_provider.dart';
import '../services/auth_service.dart';
import '../services/read_repository.dart';
import '../widgets/help_dialog.dart';
import '../widgets/language_selector.dart';

final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Uma única tela para entrar OU criar conta (alternando no topo do formulário).
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _isRegister = false;
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _messageFor(FirebaseAuthException e, AppLocalizations l) {
    switch (e.code) {
      case 'invalid-email':
        return l.errorInvalidEmail;
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'invalid-login-credentials':
        return l.errorWrongCredentials;
      case 'email-already-in-use':
        return l.errorEmailInUse;
      case 'weak-password':
        return l.errorShortPassword;
      case 'network-request-failed':
        return l.errorNetwork;
      case 'popup-closed-by-user':
      case 'cancelled-popup-request':
      case 'canceled':
        return null; // a pessoa desistiu: não mostra erro
      default:
        return l.errorGeneric;
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    final l = context.l10n;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await action();
      final user = FirebaseAuth.instance.currentUser;
      await ReadRepository(
        userId: user?.uid,
        email: user?.email,
        prefs: ref.read(sharedPreferencesProvider),
      ).migrateGuestData();
      if (!mounted) return;
      ref.read(guestProvider.notifier).leave();
      context.go('/home');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = _messageFor(e, l));
    } catch (_) {
      if (mounted) setState(() => _error = l.errorGeneric);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final email = _email.text.trim();
    final pass = _password.text;
    _run(
      () => _isRegister
          ? AuthService.register(email, pass)
          : AuthService.signIn(email, pass),
    );
  }

  Future<void> _forgotPassword() async {
    final l = context.l10n;
    final email = _email.text.trim();
    if (!_emailRegex.hasMatch(email)) {
      setState(() => _error = l.errorInvalidEmail);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    try {
      await AuthService.sendPasswordReset(email);
      messenger.showSnackBar(SnackBar(content: Text(l.resetEmailSent)));
      if (mounted) setState(() => _error = null);
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = _messageFor(e, l));
    }
  }

  void _continueAsGuest() {
    ref.read(guestProvider.notifier).enter();
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(actions: const [HelpButton(), SizedBox(width: 4)]),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            final form = SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 36 : 24,
                    vertical: 24,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!wide)
                            // Logo com animação de entrada
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.4, end: 1),
                              duration: const Duration(milliseconds: 700),
                              curve: Curves.easeOutBack,
                              builder: (context, t, child) => Opacity(
                                opacity: ((t - 0.4) / 0.6).clamp(0.0, 1.0),
                                child: Transform.scale(scale: t, child: child),
                              ),
                              child: Column(
                                children: [
                                  CircleAvatar(
                                    radius: 36,
                                    backgroundColor: scheme.primaryContainer,
                                    child: Icon(
                                      Icons.menu_book_rounded,
                                      size: 38,
                                      color: scheme.onPrimaryContainer,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    l.appName,
                                    style: theme.textTheme.headlineMedium
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    l.taglineRead,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (!wide) const SizedBox(height: 20),

                          // Idioma (bandeirinhas)
                          Text(
                            l.language,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          const LanguageSelector(),
                          const SizedBox(height: 24),

                          // Formulário
                          Form(
                            key: _formKey,
                            child: AutofillGroup(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SegmentedButton<bool>(
                                    segments: [
                                      ButtonSegment(
                                        value: false,
                                        label: Text(l.signIn),
                                      ),
                                      ButtonSegment(
                                        value: true,
                                        label: Text(l.createAccount),
                                      ),
                                    ],
                                    selected: {_isRegister},
                                    onSelectionChanged: (s) => setState(() {
                                      _isRegister = s.first;
                                      _error = null;
                                    }),
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _email,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    decoration: InputDecoration(
                                      labelText: l.email,
                                      prefixIcon: const Icon(
                                        Icons.email_outlined,
                                      ),
                                      border: const OutlineInputBorder(),
                                    ),
                                    validator: (v) =>
                                        _emailRegex.hasMatch((v ?? '').trim())
                                        ? null
                                        : l.errorInvalidEmail,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _password,
                                    obscureText: _obscure,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: [
                                      _isRegister
                                          ? AutofillHints.newPassword
                                          : AutofillHints.password,
                                    ],
                                    onFieldSubmitted: (_) =>
                                        _loading ? null : _submit(),
                                    decoration: InputDecoration(
                                      labelText: l.password,
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      border: const OutlineInputBorder(),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          _obscure
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                        onPressed: () => setState(
                                          () => _obscure = !_obscure,
                                        ),
                                      ),
                                    ),
                                    validator: (v) {
                                      final p = v ?? '';
                                      if (_isRegister) {
                                        return p.length >= 6
                                            ? null
                                            : l.errorShortPassword;
                                      }
                                      return p.isEmpty
                                          ? l.errorWrongCredentials
                                          : null;
                                    },
                                  ),
                                  AnimatedSize(
                                    duration: const Duration(milliseconds: 200),
                                    child: _error == null
                                        ? const SizedBox(width: double.infinity)
                                        : Padding(
                                            padding: const EdgeInsets.only(
                                              top: 12,
                                            ),
                                            child: Text(
                                              _error!,
                                              style: TextStyle(
                                                color: scheme.error,
                                              ),
                                            ),
                                          ),
                                  ),
                                  const SizedBox(height: 16),
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                    ),
                                    onPressed: _loading ? null : _submit,
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      child: _loading
                                          ? const SizedBox(
                                              key: ValueKey('loading'),
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : Text(
                                              _isRegister
                                                  ? l.createAccount
                                                  : l.signIn,
                                              key: ValueKey(_isRegister),
                                            ),
                                    ),
                                  ),
                                  if (!_isRegister)
                                    TextButton(
                                      onPressed: _loading
                                          ? null
                                          : _forgotPassword,
                                      child: Text(l.forgotPassword),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Expanded(child: Divider()),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(l.orLabel),
                              ),
                              const Expanded(child: Divider()),
                            ],
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: _loading
                                ? null
                                : () => _run(AuthService.signInWithGoogle),
                            icon: const Icon(Icons.g_mobiledata, size: 32),
                            label: Text(l.continueWithGoogle),
                          ),
                          const SizedBox(height: 4),
                          TextButton(
                            onPressed: _loading ? null : _continueAsGuest,
                            child: Text(l.continueWithoutLogin),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
            if (!wide) return form;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 5, child: const _LoginBrandPanel()),
                Expanded(flex: 7, child: form),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LoginBrandPanel extends StatelessWidget {
  const _LoginBrandPanel();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Container(
      key: const ValueKey('login_brand_panel'),
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: scheme.surface,
            child: Icon(
              Icons.menu_book_rounded,
              size: 38,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            l.appName,
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: scheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l.taglineRead,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: scheme.onPrimaryContainer,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 48),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Icon(
              Icons.auto_stories_rounded,
              size: 132,
              color: scheme.primary.withValues(alpha: 0.22),
            ),
          ),
        ],
      ),
    );
  }
}
