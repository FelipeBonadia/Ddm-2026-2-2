import 'package:cloud_firestore/cloud_firestore.dart';

class ReadingSession {
  const ReadingSession({
    required this.id,
    required this.bookId,
    required this.durationMinutes,
    required this.completed,
    required this.createdAt,
    this.startPage,
    this.endPage,
    this.notes = '',
  });

  final String id;
  final String bookId;
  final int? startPage;
  final int? endPage;
  final int durationMinutes;
  final bool completed;
  final DateTime createdAt;
  final String notes;

  int get pagesRead =>
      startPage == null || endPage == null ? 0 : endPage! - startPage!;

  Map<String, Object?> toMap() => {
    'bookId': bookId,
    'startPage': startPage,
    'endPage': endPage,
    'pagesRead': pagesRead,
    'durationMinutes': durationMinutes,
    'completed': completed,
    'createdAt': createdAt.toIso8601String(),
    'notes': notes,
  };

  factory ReadingSession.fromMap(String id, Map<String, Object?> map) {
    DateTime? date(Object? value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    return ReadingSession(
      id: id,
      bookId: map['bookId'] as String? ?? '',
      startPage: (map['startPage'] as num?)?.toInt(),
      endPage: (map['endPage'] as num?)?.toInt(),
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 0,
      completed: map['completed'] as bool? ?? false,
      createdAt: date(map['createdAt']) ?? DateTime.now(),
      notes: map['notes'] as String? ?? '',
    );
  }
}
