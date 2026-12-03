import 'package:flutter_test/flutter_test.dart';
import 'package:readflow/models/book.dart';
import 'package:readflow/models/reading_note.dart';
import 'package:readflow/models/reading_session.dart';

void main() {
  test('book serialization preserves metadata and calculates progress', () {
    final createdAt = DateTime(2026, 12, 2, 9);
    final book = Book(
      id: 'book-1',
      title: 'The Quiet Reader',
      author: 'A. Writer',
      edition: '2nd Revised Edition',
      coverUrl: 'https://example.com/cover.jpg',
      totalPages: 240,
      currentPage: 60,
      category: 'Fiction',
      description: 'A story',
      status: BookStatus.reading,
      rating: 4,
      startDate: createdAt,
      createdAt: createdAt,
      updatedAt: createdAt,
    );

    final restored = Book.fromMap(book.id, book.toMap());

    expect(restored.title, book.title);
    expect(restored.author, book.author);
    expect(restored.edition, '2nd Revised Edition');
    expect(restored.status, BookStatus.reading);
    expect(restored.progress, 0.25);
    expect(restored.startDate, createdAt);
  });

  test('reading session derives pages and note retains favorite state', () {
    final now = DateTime(2026, 12, 2);
    final session = ReadingSession(
      id: 'session-1',
      bookId: 'book-1',
      startPage: 10,
      endPage: 27,
      durationMinutes: 35,
      completed: true,
      createdAt: now,
    );
    final note = ReadingNote(
      id: 'note-1',
      bookId: 'book-1',
      content: 'Remember this passage.',
      page: 18,
      createdAt: now,
      updatedAt: now,
      isFavorite: true,
    );

    expect(session.pagesRead, 17);
    expect(
      ReadingSession.fromMap(session.id, session.toMap()).pagesRead,
      17,
    );
    expect(ReadingNote.fromMap(note.id, note.toMap()).isFavorite, isTrue);
  });
}
