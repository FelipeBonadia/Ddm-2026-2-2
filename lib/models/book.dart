import 'package:cloud_firestore/cloud_firestore.dart';

enum BookStatus { wantToRead, reading, paused, completed, abandoned }

class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.totalPages,
    required this.currentPage,
    required this.category,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.edition = '',
    this.coverUrl,
    this.rating,
    this.startDate,
    this.completedAt,
  });

  final String id;
  final String title;
  final String author;
  final String edition;
  final String? coverUrl;
  final int totalPages;
  final int currentPage;
  final String category;
  final String description;
  final BookStatus status;
  final double? rating;
  final DateTime? startDate;
  final DateTime? completedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  double get progress => totalPages <= 0
      ? 0
      : (currentPage / totalPages).clamp(0.0, 1.0);

  Map<String, Object?> toMap() => {
    'title': title,
    'author': author,
    'edition': edition,
    'coverUrl': coverUrl,
    'totalPages': totalPages,
    'currentPage': currentPage,
    'category': category,
    'description': description,
    'status': status.name,
    'rating': rating,
    'startDate': startDate?.toIso8601String(),
    'completedAt': completedAt?.toIso8601String(),
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  Book copyWith({
    String? title,
    String? author,
    String? edition,
    String? coverUrl,
    bool clearCoverUrl = false,
    int? totalPages,
    int? currentPage,
    String? category,
    String? description,
    BookStatus? status,
    double? rating,
    bool clearRating = false,
    DateTime? startDate,
    bool clearStartDate = false,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    DateTime? updatedAt,
  }) => Book(
    id: id,
    title: title ?? this.title,
    author: author ?? this.author,
    edition: edition ?? this.edition,
    coverUrl: clearCoverUrl ? null : coverUrl ?? this.coverUrl,
    totalPages: totalPages ?? this.totalPages,
    currentPage: currentPage ?? this.currentPage,
    category: category ?? this.category,
    description: description ?? this.description,
    status: status ?? this.status,
    rating: clearRating ? null : rating ?? this.rating,
    startDate: clearStartDate ? null : startDate ?? this.startDate,
    completedAt: clearCompletedAt ? null : completedAt ?? this.completedAt,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory Book.fromMap(String id, Map<String, Object?> map) {
    DateTime? date(Object? value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    return Book(
      id: id,
      title: map['title'] as String? ?? '',
      author: map['author'] as String? ?? '',
      edition: map['edition'] as String? ?? '',
      coverUrl: map['coverUrl'] as String?,
      totalPages: (map['totalPages'] as num?)?.toInt() ?? 0,
      currentPage: (map['currentPage'] as num?)?.toInt() ?? 0,
      category: map['category'] as String? ?? '',
      description: map['description'] as String? ?? '',
      status: BookStatus.values.firstWhere(
        (value) => value.name == map['status'],
        orElse: () => BookStatus.wantToRead,
      ),
      rating: (map['rating'] as num?)?.toDouble(),
      startDate: date(map['startDate']),
      completedAt: date(map['completedAt']),
      createdAt: date(map['createdAt']) ?? DateTime.now(),
      updatedAt: date(map['updatedAt']) ?? DateTime.now(),
    );
  }
}
