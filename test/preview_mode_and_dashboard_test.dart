import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:readflow/core/demo_data.dart';
import 'package:readflow/l10n/gen/app_localizations.dart';
import 'package:readflow/models/book.dart';
import 'package:readflow/models/reading_goals.dart';
import 'package:readflow/models/reading_note.dart';
import 'package:readflow/models/reading_session.dart';
import 'package:readflow/pages/book_detail_page.dart';
import 'package:readflow/pages/book_form_page.dart';
import 'package:readflow/pages/dashboard_page.dart';
import 'package:readflow/pages/library_page.dart';
import 'package:readflow/pages/login_page.dart';
import 'package:readflow/pages/notes_page.dart';
import 'package:readflow/pages/reading_page.dart';
import 'package:readflow/pages/statistics_page.dart';
import 'package:readflow/core/localization/fallback_delegates.dart';
import 'package:readflow/providers/auth_provider.dart';
import 'package:readflow/providers/read_data_provider.dart';
import 'package:readflow/providers/reading_timer_provider.dart';
import 'package:readflow/providers/settings_provider.dart';
import 'package:readflow/services/read_repository.dart';
import 'package:readflow/widgets/app_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeUser implements User {
  _FakeUser(this.uid);

  @override
  final String uid;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapWithApp({
  required SharedPreferences prefs,
  required Widget child,
  bool isAuthenticated = false,
  User? currentUser,
  List<dynamic> overrides = const [],
  Locale locale = const Locale('pt'),
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      currentUserProvider.overrideWithValue(currentUser),
      isAuthenticatedProvider.overrideWithValue(isAuthenticated),
      ...overrides.cast(),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        ...fallbackLocalizationDelegates,
      ],
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'unauthenticated controllers serve demo data and block mutations',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentUserProvider.overrideWithValue(null),
          isAuthenticatedProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      final books = await container.read(booksProvider);
      final sessions = await container.read(readingSessionsProvider);
      final notes = await container.read(readingNotesProvider);
      final goals = await container.read(readingGoalsProvider);

      expect(books, isNotEmpty);
      expect(books.every((book) => book.edition.isNotEmpty), isTrue);
      expect(sessions, isNotEmpty);
      expect(notes, isNotEmpty);
      expect(goals.dailyPages, greaterThan(0));

      final sampleBook = books.first;
      await expectLater(
        container.read(booksProvider.notifier).save(sampleBook),
        throwsStateError,
      );
      await expectLater(
        container.read(booksProvider.notifier).delete(sampleBook),
        throwsStateError,
      );
      await expectLater(
        container
            .read(readingSessionsProvider.notifier)
            .record(
              ReadingSession(
                id: 's1',
                bookId: sampleBook.id,
                durationMinutes: 10,
                completed: true,
                createdAt: DateTime(2026, 12, 2),
              ),
            ),
        throwsStateError,
      );
      await expectLater(
        container
            .read(readingNotesProvider.notifier)
            .save(
              ReadingNote(
                id: 'n1',
                bookId: sampleBook.id,
                content: 'Blocked note',
                createdAt: DateTime(2026, 12, 2),
                updatedAt: DateTime(2026, 12, 2),
              ),
            ),
        throwsStateError,
      );
      await expectLater(
        container
            .read(readingGoalsProvider.notifier)
            .save(const ReadingGoals(dailyPages: 99)),
        throwsStateError,
      );

      container.read(readingTimerProvider.notifier).start(sampleBook.id);
      expect(container.read(readingTimerProvider).isRunning, isFalse);
    },
  );

  testWidgets(
    'unauthenticated homepage shows demo showcase, guide, and blocks edits',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language': 'pt'});
      final prefs = await SharedPreferences.getInstance();
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        _wrapWithApp(
          prefs: prefs,
          child: const AppShell(location: '/home', child: DashboardPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Modo visualização'), findsOneWidget);
      expect(find.text('1984'), findsWidgets);
      expect(find.text('Sobre o ReadFlow'), findsWidgets);
      expect(find.byType(FloatingActionButton), findsNothing);

      final editGoalsIcon = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.edit_rounded),
      );
      expect(editGoalsIcon.onPressed, isNull);
    },
  );

  testWidgets(
    'unauthenticated reading, detail, and notes pages are read-only',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language': 'pt'});
      final prefs = await SharedPreferences.getInstance();
      final demoBook = DemoData.books('pt').first;

      await tester.pumpWidget(
        _wrapWithApp(
          prefs: prefs,
          child: const Scaffold(body: ReadingPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Entre na sua conta para usar o temporizador e salvar sessões.',
        ),
        findsOneWidget,
      );
      final startButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Começar a ler'),
      );
      expect(startButton.onPressed, isNull);

      await tester.pumpWidget(
        _wrapWithApp(
          prefs: prefs,
          child: BookDetailPage(bookId: demoBook.id),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(demoBook.edition), findsOneWidget);
      expect(find.byIcon(Icons.edit_rounded), findsWidgets);
      final updateProgressButton = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, 'Atualizar progresso'),
      );
      expect(updateProgressButton.onPressed, isNull);

      await tester.pumpWidget(
        _wrapWithApp(prefs: prefs, child: const NotesPage()),
      );
      await tester.pumpAndSettle();

      final addNoteIcon = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.add),
      );
      expect(addNoteIcon.onPressed, isNull);
      expect(find.byType(PopupMenuButton<String>), findsNothing);
    },
  );

  testWidgets('authenticated empty homepage displays starter books and CTAs', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final emptyRepo = ReadRepository(
      userId: null,
      email: 'reader@example.com',
      prefs: prefs,
    );
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrapWithApp(
        prefs: prefs,
        isAuthenticated: true,
        overrides: [readRepositoryProvider.overrideWithValue(emptyRepo)],
        child: const AppShell(location: '/home', child: DashboardPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Modo visualização'), findsNothing);
    expect(find.text('Monte seu espaço de leitura'), findsOneWidget);
    expect(find.text('Sugestões para começar sua estante'), findsOneWidget);
    expect(find.text('Adicionar à estante'), findsWidgets);
    expect(find.text('Sobre o ReadFlow'), findsWidgets);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byKey(const Key('home_add_book')), findsOneWidget);

    await tester.pumpWidget(
      _wrapWithApp(
        prefs: prefs,
        isAuthenticated: true,
        overrides: [readRepositoryProvider.overrideWithValue(emptyRepo)],
        child: const AppShell(location: '/library', child: LibraryPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('notes are a bottom navigation destination', (tester) async {
    SharedPreferences.setMockInitialValues({'language': 'pt'});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrapWithApp(
        prefs: prefs,
        child: const AppShell(location: '/notes', child: NotesPage()),
      ),
    );
    await tester.pumpAndSettle();

    final navigationBar = tester.widget<NavigationBar>(
      find.byType(NavigationBar),
    );
    expect(navigationBar.destinations, hasLength(5));
    expect(navigationBar.selectedIndex, 4);
    expect(find.byIcon(Icons.help_outline), findsOneWidget);
  });

  testWidgets('help is shown once on a user first login', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const userId = 'first-login-test';

    Widget buildApp(Key key) => _wrapWithApp(
      prefs: prefs,
      isAuthenticated: true,
      currentUser: _FakeUser(userId),
      child: AppShell(
        key: key,
        location: '/home',
        child: const Scaffold(body: Text('Home')),
      ),
    );

    await tester.pumpWidget(buildApp(const ValueKey('first')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(prefs.getBool('readflow_first_login_help_seen_$userId'), isTrue);

    await tester.pumpWidget(buildApp(const ValueKey('second')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('login uses a full-height brand panel on wide screens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'language': 'pt'});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      _wrapWithApp(prefs: prefs, child: const LoginPage()),
    );
    await tester.pumpAndSettle();

    final brandPanel = find.byKey(const ValueKey('login_brand_panel'));
    expect(brandPanel, findsOneWidget);
    expect(tester.getSize(brandPanel).height, greaterThan(700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('login actions fit at 320px in every locale', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    for (final locale in AppLocalizations.supportedLocales) {
      await tester.pumpWidget(
        _wrapWithApp(
          prefs: prefs,
          locale: locale,
          child: const LoginPage(),
        ),
      );
      await tester.pumpAndSettle();

      final l = await AppLocalizations.delegate.load(locale);
      expect(
        find.descendant(
          of: find.byType(AppBar),
          matching: find.widgetWithText(TextButton, l.continueWithoutLogin),
        ),
        findsOneWidget,
        reason: 'continueWithoutLogin must be in the app bar for $locale',
      );
      expect(find.text(l.continueWithGoogle), findsOneWidget);
      expect(
        tester.takeException(),
        isNull,
        reason: 'login must not overflow at 320px for $locale',
      );
    }
  });

  testWidgets(
    'logging a reading session enforces start > current and end <= total',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language': 'pt'});
      final prefs = await SharedPreferences.getInstance();
      final localRepo = ReadRepository(
        userId: null,
        email: 'reader@example.com',
        prefs: prefs,
      );
      final now = DateTime(2026, 12, 2, 10);
      await localRepo.saveBook(
        Book(
          id: 'book-1',
          title: 'Livro Teste',
          author: 'Escritor Teste',
          edition: '1ª edição',
          totalPages: 100,
          currentPage: 20,
          category: 'Ficção',
          description: '',
          status: BookStatus.reading,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        _wrapWithApp(
          prefs: prefs,
          isAuthenticated: true,
          overrides: [readRepositoryProvider.overrideWithValue(localRepo)],
          child: const Scaffold(body: ReadingPage()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Registrar sessão manualmente'));
      await tester.pumpAndSettle();

      // Start page pre-filled with currentPage + 1 = 21.
      expect(find.text('21'), findsOneWidget);

      // Try start <= currentPage (e.g. 20) and end > totalPages (e.g. 120).
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Página inicial'),
        '20',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Página final'),
        '120',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();

      expect(
        find.text('A página inicial deve ser maior que a página atual (20).'),
        findsOneWidget,
      );
      expect(
        find.text('A página final deve ser menor ou igual ao total (100).'),
        findsOneWidget,
      );

      // Fix to valid range: start = 21 > 20, end = 45 <= 100.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Página inicial'),
        '21',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Página final'),
        '45',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();

      final sessions = await localRepo.fetchSessions();
      final books = await localRepo.fetchBooks();
      expect(sessions, hasLength(1));
      expect(sessions.single.startPage, 21);
      expect(sessions.single.endPage, 45);
      expect(books.single.currentPage, 45);
    },
  );

  testWidgets('saving a book with title, writer, and optional edition works', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final localRepo = ReadRepository(
      userId: null,
      email: 'reader@example.com',
      prefs: prefs,
    );
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final router = GoRouter(
      initialLocation: '/book/new',
      routes: [
        GoRoute(path: '/book/new', builder: (_, _) => const BookFormPage()),
        GoRoute(
          path: '/book/:bookId',
          builder: (_, state) =>
              BookDetailPage(bookId: state.pathParameters['bookId']!),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentUserProvider.overrideWithValue(null),
          isAuthenticatedProvider.overrideWithValue(true),
          readRepositoryProvider.overrideWithValue(localRepo),
        ],
        child: MaterialApp.router(
          locale: const Locale('pt'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Título'),
      'Memórias Póstumas de Brás Cubas',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Escritor'),
      'Machado de Assis',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Edição (opcional)'),
      'Edição Crítica',
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
    await tester.pumpAndSettle();

    final savedBooks = await localRepo.fetchBooks();
    expect(savedBooks, hasLength(1));
    expect(savedBooks.single.title, 'Memórias Póstumas de Brás Cubas');
    expect(savedBooks.single.author, 'Machado de Assis');
    expect(savedBooks.single.edition, 'Edição Crítica');
    expect(find.text('Memórias Póstumas de Brás Cubas'), findsWidgets);
    expect(find.text('Edição Crítica'), findsOneWidget);
  });

  testWidgets(
    'all main pages render without layout overflow on narrow mobile',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language': 'pt'});
      final prefs = await SharedPreferences.getInstance();
      final demoBook = DemoData.books('pt').first;
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      for (final page in [
        const AppShell(location: '/home', child: DashboardPage()),
        const AppShell(location: '/library', child: LibraryPage()),
        const AppShell(location: '/reading', child: ReadingPage()),
        const AppShell(location: '/stats', child: StatisticsPage()),
        BookDetailPage(bookId: demoBook.id),
        const LoginPage(),
        const NotesPage(),
        const BookFormPage(),
      ]) {
        await tester.pumpWidget(_wrapWithApp(prefs: prefs, child: page));
        await tester.pumpAndSettle();
      }

      // Also verify Library list view on narrow mobile.
      await tester.pumpWidget(
        _wrapWithApp(
          prefs: prefs,
          child: const AppShell(location: '/library', child: LibraryPage()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.view_list_rounded));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
