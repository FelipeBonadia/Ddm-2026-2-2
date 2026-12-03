class ReadingGoals {
  const ReadingGoals({
    this.dailyPages = 20,
    this.dailyMinutes = 30,
    this.booksPerMonth = 2,
    this.booksPerYear = 24,
  });

  final int dailyPages;
  final int dailyMinutes;
  final int booksPerMonth;
  final int booksPerYear;

  Map<String, Object?> toMap() => {
    'dailyPages': dailyPages,
    'dailyMinutes': dailyMinutes,
    'booksPerMonth': booksPerMonth,
    'booksPerYear': booksPerYear,
  };

  factory ReadingGoals.fromMap(Map<String, Object?> map) => ReadingGoals(
    dailyPages: (map['dailyPages'] as num?)?.toInt() ?? 20,
    dailyMinutes: (map['dailyMinutes'] as num?)?.toInt() ?? 30,
    booksPerMonth: (map['booksPerMonth'] as num?)?.toInt() ?? 2,
    booksPerYear: (map['booksPerYear'] as num?)?.toInt() ?? 24,
  );
}
