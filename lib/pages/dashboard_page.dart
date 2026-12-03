import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/demo_data.dart';
import '../core/book_genres.dart';
import '../core/l10n_ext.dart';
import '../models/book.dart';
import '../models/reading_goals.dart';
import '../models/reading_note.dart';
import '../models/reading_session.dart';
import '../providers/auth_provider.dart';
import '../providers/read_data_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/book_widgets.dart';
import '../widgets/goals_dialog.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booksFuture = ref.watch(booksProvider);
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    final languageCode = ref.watch(
      settingsProvider.select((settings) => settings.languageCode),
    );

    return FutureBuilder<List<Book>>(
      future: booksFuture,
      builder: (context, booksSnapshot) {
        if (booksSnapshot.hasError) {
          return _DashboardError(
            onRetry: () => ref.read(booksProvider.notifier).reload(),
          );
        }
        if (!booksSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return FutureBuilder<List<ReadingSession>>(
          future: ref.watch(readingSessionsProvider),
          builder: (context, sessionsSnapshot) {
            if (sessionsSnapshot.hasError) {
              return _DashboardError(
                onRetry: () =>
                    ref.read(readingSessionsProvider.notifier).reload(),
              );
            }
            if (!sessionsSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return FutureBuilder<ReadingGoals>(
              future: ref.watch(readingGoalsProvider),
              builder: (context, goalsSnapshot) {
                if (goalsSnapshot.hasError) {
                  return _DashboardError(
                    onRetry: () =>
                        ref.read(readingGoalsProvider.notifier).reload(),
                  );
                }
                if (!goalsSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return FutureBuilder<List<ReadingNote>>(
                  future: ref.watch(readingNotesProvider),
                  builder: (context, notesSnapshot) {
                    if (notesSnapshot.hasError) {
                      return _DashboardError(
                        onRetry: () =>
                            ref.read(readingNotesProvider.notifier).reload(),
                      );
                    }
                    if (!notesSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return _DashboardContent(
                      books: booksSnapshot.data!,
                      sessions: sessionsSnapshot.data!,
                      goals: goalsSnapshot.data!,
                      notes: notesSnapshot.data!,
                      readerName: ref.watch(currentUserProvider)?.displayName,
                      isAuthenticated: isAuthenticated,
                      languageCode: languageCode,
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _DashboardContent extends ConsumerWidget {
  const _DashboardContent({
    required this.books,
    required this.sessions,
    required this.goals,
    required this.notes,
    required this.readerName,
    required this.isAuthenticated,
    required this.languageCode,
  });

  final List<Book> books;
  final List<ReadingSession> sessions;
  final ReadingGoals goals;
  final List<ReadingNote> notes;
  final String? readerName;
  final bool isAuthenticated;
  final String languageCode;

  Future<void> _addStarterBook(
    BuildContext context,
    WidgetRef ref,
    Book template,
  ) async {
    final l = context.l10n;
    final now = DateTime.now();
    final newBook = Book(
      id: ref.read(booksProvider.notifier).newId(),
      title: template.title,
      author: template.author,
      edition: template.edition,
      coverUrl: template.coverUrl,
      totalPages: template.totalPages,
      currentPage: 0,
      category: template.category,
      description: template.description,
      status: BookStatus.wantToRead,
      createdAt: now,
      updatedAt: now,
    );
    await ref.read(booksProvider.notifier).save(newBook);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${l.bookSaved}: ${newBook.title}')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final completedSessions = sessions
        .where((session) => session.completed)
        .toList();
    final todaySessions = completedSessions
        .where((session) => _sameDay(session.createdAt, now))
        .toList();
    final todayPages = todaySessions.fold<int>(
      0,
      (total, session) => total + session.pagesRead,
    );
    final todayMinutes = todaySessions.fold<int>(
      0,
      (total, session) => total + session.durationMinutes,
    );
    final totalPagesRead = completedSessions.fold<int>(
      0,
      (total, session) => total + session.pagesRead,
    );
    final currentBooks = books
        .where((book) => book.status == BookStatus.reading)
        .toList();
    final currentBook = currentBooks.isEmpty ? null : currentBooks.first;
    final otherReadingBooks = currentBooks.skip(1).toList();
    final recentBooks = books.take(6).toList();
    final recentSessions = sessions.take(5).toList();
    final completedCount = books
        .where((book) => book.status == BookStatus.completed)
        .length;
    final monthBooks = books.where((book) {
      final date = book.completedAt;
      return book.status == BookStatus.completed &&
          date != null &&
          date.year == now.year &&
          date.month == now.month;
    }).length;
    final yearBooks = books.where((book) {
      final date = book.completedAt;
      return book.status == BookStatus.completed &&
          date != null &&
          date.year == now.year;
    }).length;
    final featuredNotes = [...notes]
      ..sort((a, b) {
        if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

    final name = readerName?.trim().split(RegExp(r'\s+')).first;
    final greeting = name == null || name.isEmpty
        ? l.greetingRead
        : l.welcomeReader(name);
    final dateText = DateFormat.yMMMMEEEEd(
      Localizations.localeOf(context).toLanguageTag(),
    ).format(now);

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final medium = constraints.maxWidth >= 640;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(wide ? 24 : 16, 26, wide ? 24 : 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 16,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.end,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateText,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        greeting,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontFamily: 'serif',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (isAuthenticated && books.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () => context.go('/reading'),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l.startReading),
                    ),
                  if (isAuthenticated)
                    FilledButton.icon(
                      key: const Key('home_add_book'),
                      onPressed: () => context.push('/book/new'),
                      icon: const Icon(Icons.add_rounded),
                      label: Text(l.addBook),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              _OverviewMetricsStrip(
                wide: wide,
                medium: medium,
                totalBooks: books.length,
                readingNow: currentBooks.length,
                completedBooks: completedCount,
                totalPagesRead: totalPagesRead,
              ),
              const SizedBox(height: 22),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: _CurrentBookPanel(
                        book: currentBook,
                        otherReadingBooks: otherReadingBooks,
                        hasAnyBooks: books.isNotEmpty,
                        isAuthenticated: isAuthenticated,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: _GoalsPanel(
                        goals: goals,
                        todayPages: todayPages,
                        todayMinutes: todayMinutes,
                        monthBooks: monthBooks,
                        yearBooks: yearBooks,
                        onEdit: isAuthenticated
                            ? () => showGoalsDialog(context, goals)
                            : null,
                      ),
                    ),
                  ],
                )
              else ...[
                _CurrentBookPanel(
                  book: currentBook,
                  otherReadingBooks: otherReadingBooks,
                  hasAnyBooks: books.isNotEmpty,
                  isAuthenticated: isAuthenticated,
                ),
                const SizedBox(height: 16),
                _GoalsPanel(
                  goals: goals,
                  todayPages: todayPages,
                  todayMinutes: todayMinutes,
                  monthBooks: monthBooks,
                  yearBooks: yearBooks,
                  onEdit: isAuthenticated
                      ? () => showGoalsDialog(context, goals)
                      : null,
                ),
              ],
              const SizedBox(height: 28),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: books.isEmpty
                          ? _StarterShelf(
                              suggestions: DemoData.starterSuggestions(
                                languageCode,
                              ),
                              isAuthenticated: isAuthenticated,
                              onAddStarter: (template) =>
                                  _addStarterBook(context, ref, template),
                            )
                          : _RecentlyAdded(books: recentBooks),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: _RecentActivity(
                        books: books,
                        sessions: recentSessions,
                        isAuthenticated: isAuthenticated,
                      ),
                    ),
                  ],
                )
              else ...[
                if (books.isEmpty)
                  _StarterShelf(
                    suggestions: DemoData.starterSuggestions(languageCode),
                    isAuthenticated: isAuthenticated,
                    onAddStarter: (template) =>
                        _addStarterBook(context, ref, template),
                  )
                else
                  _RecentlyAdded(books: recentBooks),
                const SizedBox(height: 24),
                _RecentActivity(
                  books: books,
                  sessions: recentSessions,
                  isAuthenticated: isAuthenticated,
                ),
              ],
              const SizedBox(height: 28),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: _ShelfOverview(books: books)),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 7,
                      child: _FeaturedNotesSection(
                        books: books,
                        notes: featuredNotes.take(3).toList(),
                      ),
                    ),
                  ],
                )
              else ...[
                _ShelfOverview(books: books),
                const SizedBox(height: 24),
                _FeaturedNotesSection(
                  books: books,
                  notes: featuredNotes.take(3).toList(),
                ),
              ],
              const SizedBox(height: 28),
              _AppGuideSection(wide: wide, medium: medium),
            ],
          ),
        );
      },
    );
  }

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;
}

class _OverviewMetricsStrip extends StatelessWidget {
  const _OverviewMetricsStrip({
    required this.wide,
    required this.medium,
    required this.totalBooks,
    required this.readingNow,
    required this.completedBooks,
    required this.totalPagesRead,
  });

  final bool wide;
  final bool medium;
  final int totalBooks;
  final int readingNow;
  final int completedBooks;
  final int totalPagesRead;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final items = [
      (
        icon: Icons.library_books_outlined,
        label: l.statTotalBooks,
        value: '$totalBooks',
      ),
      (
        icon: Icons.auto_stories_outlined,
        label: l.statReadingNow,
        value: '$readingNow',
      ),
      (
        icon: Icons.task_alt_rounded,
        label: l.statBooksCompleted,
        value: '$completedBooks',
      ),
      (
        icon: Icons.menu_book_rounded,
        label: l.statPagesRead,
        value: '$totalPagesRead',
      ),
    ];

    Widget buildCard(({IconData icon, String label, String value}) item) =>
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.primaryContainer.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item.icon,
                    size: 20,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        item.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

    Widget buildRow(List<({IconData icon, String label, String value})> row) =>
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < row.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(child: buildCard(row[i])),
              ],
            ],
          ),
        );

    if (medium) {
      return buildRow(items);
    }
    return Column(
      children: [
        buildRow(items.sublist(0, 2)),
        const SizedBox(height: 12),
        buildRow(items.sublist(2, 4)),
      ],
    );
  }
}

class _CurrentBookPanel extends StatelessWidget {
  const _CurrentBookPanel({
    required this.book,
    required this.otherReadingBooks,
    required this.hasAnyBooks,
    required this.isAuthenticated,
  });

  final Book? book;
  final List<Book> otherReadingBooks;
  final bool hasAnyBooks;
  final bool isAuthenticated;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    if (book == null) {
      return Card(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
        child: Padding(
          padding: const EdgeInsets.all(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 30,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasAnyBooks ? l.noCurrentBook : l.quickStartTitle,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontFamily: 'serif',
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l.quickStartBody,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => context.go('/library'),
                    icon: const Icon(Icons.shelves),
                    label: Text(l.navLibrary),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final remainingPages = math.max(0, book!.totalPages - book!.currentPage);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showWideCover = constraints.maxWidth >= 520;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showWideCover) ...[
                      SizedBox(
                        width: 132,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => context.push('/book/${book!.id}'),
                          child: BookCover(book: book!),
                        ),
                      ),
                      const SizedBox(width: 22),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                l.currentBook.toUpperCase(),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.primary,
                                  letterSpacing: 1.1,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (book!.category.trim().isNotEmpty)
                                Chip(
                                  label: Text(
                                    bookGenreLabel(l, book!.category),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            book!.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontFamily: 'serif',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book!.edition.trim().isEmpty
                                ? book!.author
                                : '${book!.author} · ${book!.edition.trim()}',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (book!.description.trim().isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              book!.description.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          BookProgress(book: book!),
                          const SizedBox(height: 4),
                          Text(
                            l.pagesRemaining(remainingPages),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              Tooltip(
                                message: isAuthenticated
                                    ? ''
                                    : l.loginRequiredAction,
                                child: FilledButton.icon(
                                  onPressed: isAuthenticated
                                      ? () => context.go(
                                          Uri(
                                            path: '/reading',
                                            queryParameters: {
                                              'bookId': book!.id,
                                            },
                                          ).toString(),
                                        )
                                      : null,
                                  icon: const Icon(Icons.play_arrow_rounded),
                                  label: Text(l.continueReading),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () =>
                                    context.push('/book/${book!.id}'),
                                icon: const Icon(Icons.visibility_outlined),
                                label: Text(l.viewDetails),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (otherReadingBooks.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${l.alsoReading}:',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      for (final extra in otherReadingBooks.take(3))
                        ActionChip(
                          avatar: const Icon(Icons.menu_book_rounded, size: 16),
                          label: Text(
                            '${extra.title} · ${(extra.progress * 100).round()}%',
                          ),
                          onPressed: () => context.push('/book/${extra.id}'),
                        ),
                    ],
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GoalsPanel extends StatelessWidget {
  const _GoalsPanel({
    required this.goals,
    required this.todayPages,
    required this.todayMinutes,
    required this.monthBooks,
    required this.yearBooks,
    required this.onEdit,
  });

  final ReadingGoals goals;
  final int todayPages;
  final int todayMinutes;
  final int monthBooks;
  final int yearBooks;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.goalProgress,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: 'serif',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: onEdit != null ? l.editGoals : l.loginRequiredAction,
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _GoalLine(
              label: l.dailyPagesGoal,
              current: todayPages,
              target: goals.dailyPages,
              suffix: 'p',
            ),
            const SizedBox(height: 16),
            _GoalLine(
              label: l.dailyMinutesGoal,
              current: todayMinutes,
              target: goals.dailyMinutes,
              suffix: l.minutes,
            ),
            const SizedBox(height: 16),
            _GoalLine(
              label: l.monthlyBooksGoal,
              current: monthBooks,
              target: goals.booksPerMonth,
              suffix: '',
            ),
            const SizedBox(height: 16),
            _GoalLine(
              label: l.yearlyBooksGoal,
              current: yearBooks,
              target: goals.booksPerYear,
              suffix: '',
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalLine extends StatelessWidget {
  const _GoalLine({
    required this.label,
    required this.current,
    required this.target,
    required this.suffix,
  });

  final String label;
  final int current;
  final int target;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = target <= 0 ? 0.0 : (current / target).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            Text(
              '$current / $target${suffix.isEmpty ? '' : ' $suffix'}',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: progress),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 6,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentlyAdded extends StatelessWidget {
  const _RecentlyAdded({required this.books});

  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.recentlyAdded,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/library'),
              child: Text(l.navLibrary),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < books.length; index++) ...[
                if (index > 0) const SizedBox(width: 16),
                SizedBox(
                  width: 142,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => context.push('/book/${books[index].id}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 142,
                          child: BookCover(book: books[index]),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          books[index].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          books[index].edition.trim().isEmpty
                              ? books[index].author
                              : '${books[index].author} · ${books[index].edition.trim()}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        BookProgress(book: books[index], compact: true),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _StarterShelf extends StatelessWidget {
  const _StarterShelf({
    required this.suggestions,
    required this.isAuthenticated,
    required this.onAddStarter,
  });

  final List<Book> suggestions;
  final bool isAuthenticated;
  final ValueChanged<Book> onAddStarter;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.starterBooksTitle,
          style: theme.textTheme.titleLarge?.copyWith(
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l.starterBooksSubtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var index = 0; index < suggestions.length; index++) ...[
                if (index > 0) const SizedBox(width: 16),
                SizedBox(
                  width: 160,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          BookCover(book: suggestions[index]),
                          const SizedBox(height: 8),
                          Text(
                            suggestions[index].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            suggestions[index].author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (suggestions[index].edition.trim().isNotEmpty)
                            Text(
                              suggestions[index].edition.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          const SizedBox(height: 8),
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                            ),
                            onPressed: isAuthenticated
                                ? () => onAddStarter(suggestions[index])
                                : null,
                            icon: const Icon(Icons.add, size: 16),
                            label: Text(
                              l.addToShelf,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({
    required this.books,
    required this.sessions,
    required this.isAuthenticated,
  });

  final List<Book> books;
  final List<ReadingSession> sessions;
  final bool isAuthenticated;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final byId = {for (final book in books) book.id: book};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.recentActivity,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/stats'),
              child: Text(l.navStats),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (sessions.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_stories_outlined,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(l.statsEmpty)),
                    ],
                  ),
                  if (isAuthenticated && books.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    FilledButton.tonalIcon(
                      onPressed: () => context.go('/reading'),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l.startReading),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          for (final session in sessions)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: theme.colorScheme.secondaryContainer,
                  child: Icon(
                    Icons.auto_stories_outlined,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                title: Text(
                  byId[session.bookId]?.title ?? l.navLibrary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  '${DateFormat.MMMd(locale).format(session.createdAt)} · '
                  '${session.durationMinutes} ${l.minutes} · '
                  '${session.pagesRead} ${l.bookTotalPages.toLowerCase()}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: byId[session.bookId] == null
                    ? null
                    : () => context.push('/book/${session.bookId}'),
              ),
            ),
      ],
    );
  }
}

class _ShelfOverview extends StatelessWidget {
  const _ShelfOverview({required this.books});

  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final total = books.length;
    final statuses = [
      BookStatus.reading,
      BookStatus.wantToRead,
      BookStatus.completed,
      BookStatus.paused,
      BookStatus.abandoned,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.shelfOverview,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: 'serif',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/library'),
                  child: Text(l.navLibrary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (final status in statuses) ...[
              Builder(
                builder: (context) {
                  final count = books
                      .where((book) => book.status == status)
                      .length;
                  final ratio = total == 0 ? 0.0 : count / total;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                bookStatusLabel(l, status),
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              '$count',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeaturedNotesSection extends StatelessWidget {
  const _FeaturedNotesSection({required this.books, required this.notes});

  final List<Book> books;
  final List<ReadingNote> notes;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final byId = {for (final book in books) book.id: book};

    if (notes.isEmpty) {
      final tips = [
        (Icons.menu_book_rounded, l.helpLibrary),
        (Icons.timer_outlined, l.helpReadTimer),
        (Icons.notes_rounded, l.helpNotes),
      ];
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.readingTipsTitle,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              for (final (icon, text) in tips)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Icon(
                          icon,
                          size: 16,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          text,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.featuredNotes,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontFamily: 'serif',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.push('/notes'),
                  child: Text(l.viewAllNotes),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final note in notes)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.push('/notes'),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.45,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            note.isFavorite
                                ? Icons.star_rounded
                                : Icons.format_quote_rounded,
                            size: 18,
                            color: note.isFavorite
                                ? theme.colorScheme.tertiary
                                : theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              byId[note.bookId]?.title ?? l.navLibrary,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (note.page != null)
                            Text(
                              'p. ${note.page}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        note.content,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AppGuideSection extends StatelessWidget {
  const _AppGuideSection({required this.wide, required this.medium});

  final bool wide;
  final bool medium;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final tabs = [
      (
        icon: Icons.home_rounded,
        title: l.navHome,
        description: l.guideHomeDesc,
        route: '/home',
        push: false,
      ),
      (
        icon: Icons.menu_book_rounded,
        title: l.navLibrary,
        description: l.guideLibraryDesc,
        route: '/library',
        push: false,
      ),
      (
        icon: Icons.auto_stories_rounded,
        title: l.navReading,
        description: l.guideReadingDesc,
        route: '/reading',
        push: false,
      ),
      (
        icon: Icons.insights_rounded,
        title: l.navStats,
        description: l.guideStatsDesc,
        route: '/stats',
        push: false,
      ),
      (
        icon: Icons.notes_rounded,
        title: l.notesTitle,
        description: l.guideNotesDesc,
        route: '/notes',
        push: true,
      ),
    ];

    Widget buildTabCard(
      ({
        IconData icon,
        String title,
        String description,
        String route,
        bool push,
      })
      tab,
    ) => Card(
      color: scheme.surfaceContainerHighest.withValues(alpha: 0.42),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => tab.push ? context.push(tab.route) : context.go(tab.route),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 17,
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(
                      tab.icon,
                      size: 18,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      tab.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                tab.description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final columns = wide ? 3 : (medium ? 2 : 1);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    Icons.menu_book_rounded,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.appGuideTitle,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontFamily: 'serif',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l.appGuideSubtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l.appGuideIntro,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
            ),
            const SizedBox(height: 16),
            if (columns == 1)
              for (var i = 0; i < tabs.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                buildTabCard(tabs[i]),
              ]
            else
              for (var start = 0; start < tabs.length; start += columns) ...[
                if (start > 0) const SizedBox(height: 12),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = start; i < start + columns; i++) ...[
                        if (i > start) const SizedBox(width: 12),
                        Expanded(
                          child: i < tabs.length
                              ? buildTabCard(tabs[i])
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(context.l10n.errorLoad),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: Text(context.l10n.retry)),
        ],
      ),
    ),
  );
}
