import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n_ext.dart';
import '../providers/auth_provider.dart';
import '../providers/read_data_provider.dart';
import '../services/auth_service.dart';

class AccountButton extends ConsumerWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return IconButton(
      icon: _UserAvatar(user: user, size: 28),
      tooltip: context.l10n.account,
      onPressed: () => showDialog<void>(
        context: context,
        builder: (_) => const _AccountDialog(),
      ),
    );
  }
}

/// Foto da conta Google; sem foto (ou se falhar), mostra o ícone padrão.
class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.user, required this.size});

  final User? user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      user != null ? Icons.account_circle : Icons.account_circle_outlined,
      size: size,
    );
    var url = user?.photoURL;
    for (final info in user?.providerData ?? const <UserInfo>[]) {
      url ??= info.photoURL;
    }
    if (url == null || url.isEmpty) return fallback;

    return ClipOval(
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        // Na web, carrega direto em um <img>, que não depende de CORS.
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _AccountDialog extends ConsumerWidget {
  const _AccountDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final user = ref.watch(currentUserProvider);
    final guest = ref.read(guestProvider.notifier);
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final who = user?.email ?? user?.displayName ?? '';

    return AlertDialog(
      icon: Center(child: _UserAvatar(user: user, size: 48)),
      title: Text(l.account),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Text(
          user != null ? l.signedInAs(who) : l.guestModeRead,
          textAlign: TextAlign.center,
        ),
      ),
      actions: [
        TextButton(onPressed: navigator.pop, child: Text(l.close)),
        if (user != null) ...[
          TextButton.icon(
            icon: const Icon(Icons.delete_outline),
            label: Text(l.deleteAccount),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text(l.deleteAccount),
                  content: Text(l.confirmDeleteAccount),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(l.close),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(l.delete),
                    ),
                  ],
                ),
              );
              if (!context.mounted || confirmed != true) return;

              String? password;
              if (user.providerData.any(
                (provider) => provider.providerId == 'password',
              )) {
                final controller = TextEditingController();
                try {
                  password = await showDialog<String>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: Text(l.deleteAccount),
                      content: TextField(
                        controller: controller,
                        autofocus: true,
                        obscureText: true,
                        decoration: InputDecoration(labelText: l.password),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(l.close),
                        ),
                        FilledButton(
                          onPressed: () =>
                              Navigator.pop(context, controller.text),
                          child: Text(l.confirmAction),
                        ),
                      ],
                    ),
                  );
                } finally {
                  controller.dispose();
                }
                if (password == null || password.isEmpty) return;
              }

              try {
                await AuthService.reauthenticate(password: password);
                await ref.read(readRepositoryProvider).deleteAccountData();
                await AuthService.deleteAccount();
                ref.read(guestProvider.notifier).leave();
                navigator.pop();
                router.go('/login');
              } catch (error) {
                if (context.mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(l.errorGeneric)),
                  );
                }
              }
            },
          ),
          FilledButton.icon(
            icon: const Icon(Icons.logout),
            label: Text(l.signOut),
            onPressed: () async {
              navigator.pop();
              await AuthService.signOut();
              guest.leave();
              router.go('/login');
            },
          ),
        ] else
          FilledButton.icon(
            icon: const Icon(Icons.login),
            label: Text(l.signInOrCreate),
            onPressed: () {
              navigator.pop();
              router.go('/login');
            },
          ),
      ],
    );
  }
}
