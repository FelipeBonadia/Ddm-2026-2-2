import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/demo_data.dart';
import '../models/book.dart';
import '../models/reading_goals.dart';
import '../models/reading_note.dart';
import '../models/reading_session.dart';
import '../services/read_repository.dart';
import 'auth_provider.dart';
import 'settings_provider.dart';

final readRepositoryProvider = Provider<ReadRepository>((ref) {
  final user = ref.watch(currentUserProvider);
  return ReadRepository(
    userId: user?.uid,
    email: user?.email,
    prefs: ref.watch(sharedPreferencesProvider),
  );
});

class BooksController extends Notifier<Future<List<Book>>> {
  ReadRepository get _repository => ref.read(readRepositoryProvider);
  bool get _authenticated => ref.read(isAuthenticatedProvider);
  String get _language => ref.read(settingsProvider).languageCode;

  @override
  Future<List<Book>> build() {
    final authenticated = ref.watch(isAuthenticatedProvider);
    final language = ref.watch(
      settingsProvider.select((settings) => settings.languageCode),
    );
    if (!authenticated) {
      return Future.value(DemoData.books(language));
    }
    final future = ref.watch(readRepositoryProvider).fetchBooks();
    future.ignore();
    return future;
  }

  String newId() => _repository.newId();

  Future<void> reload() async {
    if (!_authenticated) {
      state = Future.value(DemoData.books(_language));
      return;
    }
    final future = _repository.fetchBooks();
    future.ignore();
    state = future;
  }

  Future<void> save(Book book) async {
    if (!_authenticated) {
      throw StateError('Authentication required to modify books.');
    }
    final current = await state.catchError((_) => <Book>[]);
    await _repository.saveBook(book);
    state = Future.value([
      book,
      ...current.where((item) => item.id != book.id),
    ]);
  }

  Future<void> delete(Book book) async {
    if (!_authenticated) {
      throw StateError('Authentication required to delete books.');
    }
    final current = await state.catchError((_) => <Book>[]);
    await _repository.deleteBook(book.id);
    state = Future.value(current.where((item) => item.id != book.id).toList());
    ref.invalidate(readingSessionsProvider);
    ref.invalidate(readingNotesProvider);
  }
}

final booksProvider = NotifierProvider<BooksController, Future<List<Book>>>(
  BooksController.new,
);

class ReadingSessionsController
    extends Notifier<Future<List<ReadingSession>>> {
  ReadRepository get _repository => ref.read(readRepositoryProvider);
  bool get _authenticated => ref.read(isAuthenticatedProvider);
  String get _language => ref.read(settingsProvider).languageCode;

  @override
  Future<List<ReadingSession>> build() {
    final authenticated = ref.watch(isAuthenticatedProvider);
    final language = ref.watch(
      settingsProvider.select((settings) => settings.languageCode),
    );
    if (!authenticated) {
      return Future.value(DemoData.sessions(language));
    }
    final future = ref.watch(readRepositoryProvider).fetchSessions();
    future.ignore();
    return future;
  }

  Future<void> record(ReadingSession session) async {
    if (!_authenticated) {
      throw StateError('Authentication required to record reading sessions.');
    }
    final current = await state.catchError((_) => <ReadingSession>[]);
    await _repository.recordSession(session);
    state = Future.value([session, ...current]);
    ref.invalidate(booksProvider);
  }

  Future<void> reload() async {
    if (!_authenticated) {
      state = Future.value(DemoData.sessions(_language));
      return;
    }
    final future = _repository.fetchSessions();
    future.ignore();
    state = future;
  }
}

final readingSessionsProvider =
    NotifierProvider<ReadingSessionsController, Future<List<ReadingSession>>>(
      ReadingSessionsController.new,
    );

class ReadingNotesController extends Notifier<Future<List<ReadingNote>>> {
  ReadRepository get _repository => ref.read(readRepositoryProvider);
  bool get _authenticated => ref.read(isAuthenticatedProvider);
  String get _language => ref.read(settingsProvider).languageCode;

  @override
  Future<List<ReadingNote>> build() {
    final authenticated = ref.watch(isAuthenticatedProvider);
    final language = ref.watch(
      settingsProvider.select((settings) => settings.languageCode),
    );
    if (!authenticated) {
      return Future.value(DemoData.notes(language));
    }
    final future = ref.watch(readRepositoryProvider).fetchNotes();
    future.ignore();
    return future;
  }

  Future<void> save(ReadingNote note) async {
    if (!_authenticated) {
      throw StateError('Authentication required to modify notes.');
    }
    final current = await state.catchError((_) => <ReadingNote>[]);
    await _repository.saveNote(note);
    state = Future.value([
      note,
      ...current.where((item) => item.id != note.id),
    ]);
  }

  Future<void> delete(ReadingNote note) async {
    if (!_authenticated) {
      throw StateError('Authentication required to delete notes.');
    }
    final current = await state.catchError((_) => <ReadingNote>[]);
    await _repository.deleteNote(note.id);
    state = Future.value(current.where((item) => item.id != note.id).toList());
  }

  Future<void> reload() async {
    if (!_authenticated) {
      state = Future.value(DemoData.notes(_language));
      return;
    }
    final future = _repository.fetchNotes();
    future.ignore();
    state = future;
  }
}

final readingNotesProvider =
    NotifierProvider<ReadingNotesController, Future<List<ReadingNote>>>(
      ReadingNotesController.new,
    );

class ReadingGoalsController extends Notifier<Future<ReadingGoals>> {
  ReadRepository get _repository => ref.read(readRepositoryProvider);
  bool get _authenticated => ref.read(isAuthenticatedProvider);

  @override
  Future<ReadingGoals> build() {
    final authenticated = ref.watch(isAuthenticatedProvider);
    if (!authenticated) {
      return Future.value(DemoData.goals());
    }
    final future = ref.watch(readRepositoryProvider).fetchGoals();
    future.ignore();
    return future;
  }

  Future<void> save(ReadingGoals goals) async {
    if (!_authenticated) {
      throw StateError('Authentication required to update reading goals.');
    }
    await _repository.saveGoals(goals);
    state = Future.value(goals);
  }

  Future<void> reload() async {
    if (!_authenticated) {
      state = Future.value(DemoData.goals());
      return;
    }
    final future = _repository.fetchGoals();
    future.ignore();
    state = future;
  }
}

final readingGoalsProvider =
    NotifierProvider<ReadingGoalsController, Future<ReadingGoals>>(
      ReadingGoalsController.new,
    );
