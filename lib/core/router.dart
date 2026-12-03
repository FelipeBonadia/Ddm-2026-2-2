import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../pages/dashboard_page.dart';
import '../pages/book_detail_page.dart';
import '../pages/book_form_page.dart';
import '../pages/library_page.dart';
import '../pages/login_page.dart';
import '../pages/notes_page.dart';
import '../pages/reading_page.dart';
import '../pages/settings_page.dart';
import '../pages/statistics_page.dart';
import '../providers/auth_provider.dart';
import '../widgets/app_shell.dart';

CustomTransitionPage<void> _fade(GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionsBuilder: (context, animation, secondary, child) =>
          FadeTransition(opacity: animation, child: child),
    );

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.onDispose(refresh.dispose);
  ref.listen(isAuthenticatedProvider, (prev, next) => refresh.value++);
  ref.listen(guestProvider, (prev, next) => refresh.value++);

  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final signedIn = ref.read(isAuthenticatedProvider);
      final guest = ref.read(guestProvider);
      final location = state.matchedLocation;
      if (location == '/login') return signedIn ? '/home' : null;
      if (!signedIn && !guest) return '/login';
      if (!signedIn &&
          (location == '/book/new' || location.endsWith('/edit'))) {
        return '/login';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (context, state) => '/home'),
      GoRoute(path: '/login', builder: (context, state) => const LoginPage()),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/home',
            pageBuilder: (context, state) =>
                _fade(state, const DashboardPage()),
          ),
          GoRoute(path: '/library', builder: (context, state) => const LibraryPage()),
          GoRoute(
            path: '/reading',
            builder: (context, state) => ReadingPage(
              initialBookId: state.uri.queryParameters['bookId'],
            ),
          ),
          GoRoute(
            path: '/stats',
            builder: (context, state) => const StatisticsPage(),
          ),
          GoRoute(
            path: '/notes',
            builder: (context, state) => NotesPage(
              initialBookId: state.uri.queryParameters['bookId'],
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/book/new',
        builder: (context, state) => const BookFormPage(),
      ),
      GoRoute(
        path: '/book/:bookId',
        builder: (context, state) =>
            BookDetailPage(bookId: state.pathParameters['bookId']!),
      ),
      GoRoute(
        path: '/book/:bookId/edit',
        builder: (context, state) => BookFormPage(
          bookId: state.pathParameters['bookId']!,
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
