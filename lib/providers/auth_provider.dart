import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Emite sempre que o usuário entra ou sai.
final authStateProvider = StreamProvider<User?>(
  (ref) => FirebaseAuth.instance.authStateChanges(),
);

/// Usuário atual (null = visitante / sem login).
final currentUserProvider = Provider<User?>((ref) {
  ref.watch(authStateProvider); // reconstrói quando o login muda
  return FirebaseAuth.instance.currentUser;
});

/// Indica se há uma sessão autenticada ativa.
final isAuthenticatedProvider = Provider<bool>(
  (ref) => ref.watch(currentUserProvider) != null,
);

/// "Continuar sem login" (somente para a sessão atual, abrindo sempre no login).
class GuestNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void enter() => state = true;

  void leave() => state = false;
}

final guestProvider = NotifierProvider<GuestNotifier, bool>(GuestNotifier.new);
