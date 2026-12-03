import 'package:flutter_test/flutter_test.dart';
import 'package:readflow/models/book.dart';
import 'package:readflow/models/reading_goals.dart';
import 'package:readflow/models/reading_note.dart';
import 'package:readflow/models/reading_session.dart';
import 'package:readflow/services/read_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('guest reading data persists and a session updates book progress', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = ReadRepository(
      userId: null,
      email: null,
      prefs: preferences,
    );
    final now = DateTime(2026, 12, 2, 10);
    final book = Book(
      id: 'book-1',
      title: 'The Quiet Reader',
      author: 'A. Writer',
      totalPages: 200,
      currentPage: 20,
      category: 'Fiction',
      description: '',
      status: BookStatus.reading,
      createdAt: now,
      updatedAt: now,
    );

    await repository.saveBook(book);
    await repository.recordSession(
      ReadingSession(
        id: 'session-1',
        bookId: book.id,
        startPage: 20,
        endPage: 34,
        durationMinutes: 25,
        completed: true,
        createdAt: now,
      ),
    );
    await repository.saveNote(
      ReadingNote(
        id: 'note-1',
        bookId: book.id,
        content: 'A favorite thought.',
        createdAt: now,
        updatedAt: now,
        isFavorite: true,
      ),
    );
    await repository.saveGoals(
      const ReadingGoals(dailyPages: 35, dailyMinutes: 40),
    );

    expect((await repository.fetchBooks()).single.currentPage, 34);
    expect((await repository.fetchSessions()).single.pagesRead, 14);
    expect((await repository.fetchNotes()).single.isFavorite, isTrue);
    expect((await repository.fetchGoals()).dailyPages, 35);

    await repository.deleteBook(book.id);

    expect(await repository.fetchBooks(), isEmpty);
    expect(await repository.fetchSessions(), isEmpty);
    expect(await repository.fetchNotes(), isEmpty);
  });
}
