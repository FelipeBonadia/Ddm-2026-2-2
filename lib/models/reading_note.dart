import 'package:cloud_firestore/cloud_firestore.dart';

class ReadingNote {
  const ReadingNote({
    required this.id,
    required this.bookId,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.page,
    this.isFavorite = false,
  });

  final String id;
  final String bookId;
  final String content;
  final int? page;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isFavorite;

  Map<String, Object?> toMap() => {
    'bookId': bookId,
    'content': content,
    'page': page,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'isFavorite': isFavorite,
  };

  ReadingNote copyWith({
    String? content,
    int? page,
    bool clearPage = false,
    bool? isFavorite,
    DateTime? updatedAt,
  }) => ReadingNote(
    id: id,
    bookId: bookId,
    content: content ?? this.content,
    page: clearPage ? null : page ?? this.page,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    isFavorite: isFavorite ?? this.isFavorite,
  );

  factory ReadingNote.fromMap(String id, Map<String, Object?> map) {
    DateTime? date(Object? value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    final now = DateTime.now();
    return ReadingNote(
      id: id,
      bookId: map['bookId'] as String? ?? '',
      content: map['content'] as String? ?? '',
      page: (map['page'] as num?)?.toInt(),
      createdAt: date(map['createdAt']) ?? now,
      updatedAt: date(map['updatedAt']) ?? now,
      isFavorite: map['isFavorite'] as bool? ?? false,
    );
  }
}
