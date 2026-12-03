import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/book.dart';
import '../models/reading_goals.dart';
import '../models/reading_note.dart';
import '../models/reading_session.dart';

class ReadRepository {
  ReadRepository({
    required this.userId,
    required this.email,
    required SharedPreferences prefs,
  }) : _prefs = prefs;

  final String? userId;
  final String? email;
  final SharedPreferences _prefs;

  static const _booksKey = 'readflow_books_v1';
  static const _sessionsKey = 'readflow_sessions_v1';
  static const _notesKey = 'readflow_notes_v1';
  static const _goalsKey = 'readflow_goals_v1';

  bool get _isGuest => userId == null;

  CollectionReference<Map<String, dynamic>> get _books =>
      FirebaseFirestore.instance.collection('users/$userId/books');

  CollectionReference<Map<String, dynamic>> get _sessions =>
      FirebaseFirestore.instance.collection('users/$userId/readingSessions');

  CollectionReference<Map<String, dynamic>> get _notes =>
      FirebaseFirestore.instance.collection('users/$userId/notes');

  DocumentReference<Map<String, dynamic>> get _user =>
      FirebaseFirestore.instance.doc('users/$userId');

  String newId() {
    const alphabet = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    return List.generate(
      20,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }

  Future<List<Book>> fetchBooks() async {
    if (_isGuest) {
      return _decodeList(_prefs.getString(_booksKey))
          .map((value) => Book.fromMap(value['id'] as String, value))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    await migrateGuestData();
    final snapshot = await _books.get();
    return snapshot.docs
        .map((doc) => Book.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<List<ReadingSession>> fetchSessions() async {
    if (_isGuest) {
      return _decodeList(_prefs.getString(_sessionsKey))
          .map((value) => ReadingSession.fromMap(value['id'] as String, value))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    await migrateGuestData();
    final snapshot = await _sessions.get();
    return snapshot.docs
        .map((doc) => ReadingSession.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<List<ReadingNote>> fetchNotes() async {
    if (_isGuest) {
      return _decodeList(_prefs.getString(_notesKey))
          .map((value) => ReadingNote.fromMap(value['id'] as String, value))
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }
    await migrateGuestData();
    final snapshot = await _notes.get();
    return snapshot.docs
        .map((doc) => ReadingNote.fromMap(doc.id, doc.data()))
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Future<ReadingGoals> fetchGoals() async {
    if (_isGuest) {
      final raw = _prefs.getString(_goalsKey);
      if (raw == null) return const ReadingGoals();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Stored ReadFlow goals are invalid.');
      }
      return ReadingGoals.fromMap(Map<String, Object?>.from(decoded));
    }
    await migrateGuestData();
    final snapshot = await _user.get();
    final rawGoals = snapshot.data()?['readingGoals'];
    return rawGoals is Map
        ? ReadingGoals.fromMap(Map<String, Object?>.from(rawGoals))
        : const ReadingGoals();
  }

  Future<void> saveBook(Book book) async {
    if (_isGuest) {
      await _saveLocal(_booksKey, book.id, book.toMap());
      return;
    }
    await _books.doc(book.id).set(book.toMap());
  }

  Future<void> deleteBook(String id) async {
    if (_isGuest) {
      await _removeRelatedLocal(_sessionsKey, 'bookId', id);
      await _removeRelatedLocal(_notesKey, 'bookId', id);
      await _removeLocal(_booksKey, id);
      return;
    }
    final sessions = await _sessions.where('bookId', isEqualTo: id).get();
    final notes = await _notes.where('bookId', isEqualTo: id).get();
    final documents = [
      ...sessions.docs.map((doc) => doc.reference),
      ...notes.docs.map((doc) => doc.reference),
      _books.doc(id),
    ];
    for (var start = 0; start < documents.length; start += 450) {
      final batch = FirebaseFirestore.instance.batch();
      for (final reference in documents.skip(start).take(450)) {
        batch.delete(reference);
      }
      await batch.commit();
    }
  }

  Future<void> recordSession(ReadingSession session) async {
    if (_isGuest) {
      await _saveLocal(_sessionsKey, session.id, session.toMap());
      final books = await fetchBooks();
      final index = books.indexWhere((book) => book.id == session.bookId);
      if (index >= 0) {
        await saveBook(_updatedAfterSession(books[index], session));
      }
      return;
    }

    final bookReference = _books.doc(session.bookId);
    final batch = FirebaseFirestore.instance.batch()
      ..set(_sessions.doc(session.id), session.toMap());
    final bookSnapshot = await bookReference.get();
    if (bookSnapshot.exists) {
      final book = Book.fromMap(bookSnapshot.id, bookSnapshot.data()!);
      batch.set(
        bookReference,
        _updatedAfterSession(book, session).toMap(),
      );
    }
    await batch.commit();
  }

  Book _updatedAfterSession(Book book, ReadingSession session) {
    final currentPage = session.endPage == null
        ? book.currentPage
        : max(book.currentPage, session.endPage!);
    final completed =
        book.status == BookStatus.completed ||
        (book.totalPages > 0 && currentPage >= book.totalPages);
    return book.copyWith(
      currentPage: currentPage,
      status: completed ? BookStatus.completed : BookStatus.reading,
      startDate: book.startDate ?? session.createdAt,
      completedAt: completed ? book.completedAt ?? session.createdAt : null,
      clearCompletedAt: !completed,
      updatedAt: session.createdAt,
    );
  }

  Future<void> saveNote(ReadingNote note) async {
    if (_isGuest) {
      await _saveLocal(_notesKey, note.id, note.toMap());
      return;
    }
    await _notes.doc(note.id).set(note.toMap());
  }

  Future<void> deleteNote(String id) async {
    if (_isGuest) {
      await _removeLocal(_notesKey, id);
      return;
    }
    await _notes.doc(id).delete();
  }

  Future<void> saveGoals(ReadingGoals goals) async {
    if (_isGuest) {
      final saved = await _prefs.setString(_goalsKey, jsonEncode(goals.toMap()));
      if (!saved) throw StateError('Could not save reading goals locally.');
      return;
    }
    await _ensureUserDocument();
    await _user.set(
      {'readingGoals': goals.toMap(), 'updatedAt': DateTime.now().toIso8601String()},
      SetOptions(merge: true),
    );
  }

  Future<void>? _migrationFuture;

  Future<void> migrateGuestData() {
    if (_isGuest) return Future.value();
    return _migrationFuture ??= _runMigrateGuestData().whenComplete(() {
      _migrationFuture = null;
    });
  }

  Future<void> _runMigrateGuestData() async {
    final books = _decodeList(_prefs.getString(_booksKey));
    final sessions = _decodeList(_prefs.getString(_sessionsKey));
    final notes = _decodeList(_prefs.getString(_notesKey));
    final rawGoals = _prefs.getString(_goalsKey);
    ReadingGoals? goals;

    await _migrateCollection(_books, books);
    await _migrateCollection(_sessions, sessions);
    await _migrateCollection(_notes, notes);
    if (rawGoals != null && rawGoals.isNotEmpty) {
      final decoded = jsonDecode(rawGoals);
      if (decoded is! Map) {
        throw const FormatException('Stored ReadFlow goals are invalid.');
      }
      goals = ReadingGoals.fromMap(Map<String, Object?>.from(decoded));
    }
    await _ensureUserDocument(goals: goals);

    if (books.isNotEmpty) await _removeAllLocal(_booksKey);
    if (sessions.isNotEmpty) await _removeAllLocal(_sessionsKey);
    if (notes.isNotEmpty) await _removeAllLocal(_notesKey);
    if (rawGoals != null) {
      final removed = await _prefs.remove(_goalsKey);
      if (!removed) throw StateError('Could not clear migrated reading goals.');
    }
  }

  Future<void> deleteAccountData() async {
    if (_isGuest) return;
    final snapshots = await Future.wait([
      _books.get(),
      _sessions.get(),
      _notes.get(),
    ]);
    final references = <DocumentReference<Map<String, dynamic>>>[
      ...snapshots.expand((snapshot) => snapshot.docs.map((doc) => doc.reference)),
      _user,
    ];
    for (var start = 0; start < references.length; start += 450) {
      final batch = FirebaseFirestore.instance.batch();
      for (final reference in references.skip(start).take(450)) {
        batch.delete(reference);
      }
      await batch.commit();
    }
  }

  Future<void> _ensureUserDocument({ReadingGoals? goals}) async {
    if (_isGuest) return;
    final snapshot = await _user.get();
    final existing = snapshot.data() ?? <String, dynamic>{};
    final existingGoals = existing['readingGoals'];
    final selectedGoals = goals ??
        (existingGoals is Map
            ? ReadingGoals.fromMap(Map<String, Object?>.from(existingGoals))
            : const ReadingGoals());
    final now = DateTime.now().toIso8601String();
    await _user.set({
      'email': email ?? existing['email'] as String? ?? '',
      'createdAt': existing['createdAt'] as String? ?? now,
      'updatedAt': now,
      'preferences': existing['preferences'] is Map
          ? Map<String, Object?>.from(existing['preferences'] as Map)
          : <String, Object?>{},
      'readingGoals': selectedGoals.toMap(),
    });
  }

  Future<void> _migrateCollection(
    CollectionReference<Map<String, dynamic>> collection,
    List<Map<String, Object?>> values,
  ) async {
    for (final value in values) {
      final id = value.remove('id');
      if (id is! String || id.isEmpty) {
        throw const FormatException('A local record has no valid identifier.');
      }
      await collection.doc(id).set(value);
    }
  }

  Future<void> _saveLocal(
    String key,
    String id,
    Map<String, Object?> data,
  ) async {
    final values = _decodeList(_prefs.getString(key))
      ..removeWhere((value) => value['id'] == id)
      ..add({'id': id, ...data});
    final saved = await _prefs.setString(key, jsonEncode(values));
    if (!saved) throw StateError('Could not save ReadFlow data locally.');
  }

  Future<void> _removeLocal(String key, String id) async {
    final values = _decodeList(_prefs.getString(key))
      ..removeWhere((value) => value['id'] == id);
    final saved = await _prefs.setString(key, jsonEncode(values));
    if (!saved) throw StateError('Could not update local ReadFlow data.');
  }

  Future<void> _removeRelatedLocal(
    String key,
    String field,
    String value,
  ) async {
    final values = _decodeList(_prefs.getString(key))
      ..removeWhere((item) => item[field] == value);
    final saved = await _prefs.setString(key, jsonEncode(values));
    if (!saved) throw StateError('Could not update local ReadFlow data.');
  }

  Future<void> _removeAllLocal(String key) async {
    final removed = await _prefs.remove(key);
    if (!removed) throw StateError('Could not clear migrated ReadFlow data.');
  }

  List<Map<String, Object?>> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Stored ReadFlow data is not a list.');
    }
    return decoded.map((item) {
      if (item is! Map) {
        throw const FormatException('Stored ReadFlow record is invalid.');
      }
      return Map<String, Object?>.from(item);
    }).toList();
  }
}
