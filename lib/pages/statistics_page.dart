import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/l10n_ext.dart';
import '../models/book.dart';
import '../models/reading_goals.dart';
import '../models/reading_session.dart';
import '../providers/auth_provider.dart';
import '../providers/read_data_provider.dart';
import '../widgets/goals_dialog.dart';

class StatisticsPage extends ConsumerWidget {
  const StatisticsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<List<Book>>(
      future: ref.watch(booksProvider),
      builder: (context, booksSnapshot) {
        if (booksSnapshot.hasError) {
          return _StatisticsError(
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
              return _StatisticsError(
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
                  return _StatisticsError(
                    onRetry: () =>
                        ref.read(readingGoalsProvider.notifier).reload(),
                  );
                }
                if (!goalsSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _StatisticsContent(
                  books: booksSnapshot.data!,
                  sessions: sessionsSnapshot.data!,
                  goals: goalsSnapshot.data!,
                  isAuthenticated: ref.watch(isAuthenticatedProvider),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _StatisticsContent extends StatefulWidget {
  const _StatisticsContent({
    required this.books,
    required this.sessions,
    required this.goals,
    required this.isAuthenticated,
  });

  final List<Book> books;
  final List<ReadingSession> sessions;
  final ReadingGoals goals;
  final bool isAuthenticated;

  @override
  State<_StatisticsContent> createState() => _StatisticsContentState();
}

class _StatisticsContentState extends State<_StatisticsContent> {
  String _period = 'month';

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final start = switch (_period) {
      'week' => DateTime(now.year, now.month, now.day - 6),
      'year' => DateTime(now.year, 1, 1),
      _ => DateTime(now.year, now.month, now.day - 29),
    };
    final sessions = widget.sessions
        .where(
          (session) =>
              session.completed &&
              !session.createdAt.isBefore(start) &&
              !session.createdAt.isAfter(now),
        )
        .toList();
    final completedBooks = widget.books
        .where((book) => book.status == BookStatus.completed)
        .length;
    final pagesRead = sessions.fold<int>(
      0,
      (total, session) => total + session.pagesRead,
    );
    final minutesRead = sessions.fold<int>(
      0,
      (total, session) => total + session.durationMinutes,
    );
    final averagePages = sessions.isEmpty ? 0 : pagesRead ~/ sessions.length;
    final activeDays = sessions.map((session) {
      final date = session.createdAt;
      return '${date.year}-${date.month}-${date.day}';
    }).toSet().length;
    final month = now.month;
    final year = now.year;
    final pagesToday = _sum(
      widget.sessions.where(
        (session) =>
            session.completed && _sameDay(session.createdAt, now),
      ),
      (session) => session.pagesRead,
    );
    final minutesToday = _sum(
      widget.sessions.where(
        (session) =>
            session.completed && _sameDay(session.createdAt, now),
      ),
      (session) => session.durationMinutes,
    );
    final booksThisMonth = widget.books.where((book) {
      final completedAt = book.completedAt;
      return book.status == BookStatus.completed &&
          completedAt != null &&
          completedAt.year == year &&
          completedAt.month == month;
    }).length;
    final booksThisYear = widget.books.where((book) {
      final completedAt = book.completedAt;
      return book.status == BookStatus.completed &&
          completedAt != null &&
          completedAt.year == year;
    }).length;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(wide ? 36 : 18, 24, wide ? 36 : 18, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l.navStats,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontFamily: 'serif',
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: widget.isAuthenticated
                        ? l.editGoals
                        : l.loginRequiredAction,
                    onPressed: widget.isAuthenticated
                        ? () => showGoalsDialog(context, widget.goals)
                        : null,
                    icon: const Icon(Icons.tune_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l.periodWeek),
                    selected: _period == 'week',
                    onSelected: (_) => setState(() => _period = 'week'),
                  ),
                  ChoiceChip(
                    label: Text(l.periodMonth),
                    selected: _period == 'month',
                    onSelected: (_) => setState(() => _period = 'month'),
                  ),
                  ChoiceChip(
                    label: Text(l.periodYear),
                    selected: _period == 'year',
                    onSelected: (_) => setState(() => _period = 'year'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              LayoutBuilder(
                builder: (context, cardConstraints) {
                  final columns = cardConstraints.maxWidth >= 1100
                      ? 6
                      : cardConstraints.maxWidth >= 640
                      ? 3
                      : 2;
                  final cards = [
                    _MetricCard(
                      icon: Icons.menu_book_rounded,
                      label: l.statBooksCompleted,
                      value: '$completedBooks',
                    ),
                    _MetricCard(
                      icon: Icons.auto_stories_outlined,
                      label: l.statPagesRead,
                      value: '$pagesRead',
                    ),
                    _MetricCard(
                      icon: Icons.schedule_rounded,
                      label: l.statReadingTime,
                      value: _formatMinutes(minutesRead, l.minutes),
                    ),
                    _MetricCard(
                      icon: Icons.trending_up_rounded,
                      label: l.statAvgPages,
                      value: '$averagePages',
                    ),
                    _MetricCard(
                      icon: Icons.history_rounded,
                      label: l.statSessions,
                      value: '${sessions.length}',
                    ),
                    _MetricCard(
                      icon: Icons.calendar_month_outlined,
                      label: l.statActiveDays,
                      value: '$activeDays',
                    ),
                  ];
                  return Column(
                    children: [
                      for (var start = 0; start < cards.length; start += columns) ...[
                        if (start > 0) const SizedBox(height: 12),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = start; i < start + columns; i++) ...[
                                if (i > start) const SizedBox(width: 12),
                                Expanded(child: cards[i]),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 7,
                      child: _MonthlyChart(sessions: widget.sessions),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      flex: 5,
                      child: _GoalSummary(
                        goals: widget.goals,
                        pagesToday: pagesToday,
                        minutesToday: minutesToday,
                        booksThisMonth: booksThisMonth,
                        booksThisYear: booksThisYear,
                      ),
                    ),
                  ],
                )
              else ...[
                _MonthlyChart(sessions: widget.sessions),
                const SizedBox(height: 16),
                _GoalSummary(
                  goals: widget.goals,
                  pagesToday: pagesToday,
                  minutesToday: minutesToday,
                  booksThisMonth: booksThisMonth,
                  booksThisYear: booksThisYear,
                ),
              ],
              if (sessions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: Text(
                    l.statsEmpty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  static int _sum(
    Iterable<ReadingSession> sessions,
    int Function(ReadingSession session) value,
  ) => sessions.fold(0, (total, session) => total + value(session));

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  static String _formatMinutes(int minutes, String unit) {
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    return hours == 0 ? '$minutes $unit' : '${hours}h ${remaining}m';
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({required this.sessions});

  final List<ReadingSession> sessions;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final now = DateTime.now();
    final locale = Localizations.localeOf(context).toLanguageTag();
    final months = [
      for (var offset = 5; offset >= 0; offset--)
        DateTime(now.year, now.month - offset, 1),
    ];
    final totals = [
      for (final month in months)
        sessions
            .where(
              (session) =>
                  session.completed &&
                  session.createdAt.year == month.year &&
                  session.createdAt.month == month.month,
            )
            .fold<int>(0, (sum, session) => sum + session.pagesRead),
    ];
    final maxPages = totals.fold<int>(
      0,
      (maxValue, value) => value > maxValue ? value : maxValue,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.statMonthlyProgress,
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: 'serif',
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 210,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var index = 0; index < months.length; index++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${totals[index]}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall,
                            ),
                            const SizedBox(height: 5),
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 450),
                                  width: 30,
                                  height: maxPages == 0
                                      ? 4
                                      : (totals[index] / maxPages * 132)
                                            .clamp(4, 132),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.primary,
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              DateFormat.MMM(locale).format(months[index]),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l.statPagesRead,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalSummary extends StatelessWidget {
  const _GoalSummary({
    required this.goals,
    required this.pagesToday,
    required this.minutesToday,
    required this.booksThisMonth,
    required this.booksThisYear,
  });

  final ReadingGoals goals;
  final int pagesToday;
  final int minutesToday;
  final int booksThisMonth;
  final int booksThisYear;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final goalsToShow = [
      (l.dailyPagesGoal, pagesToday, goals.dailyPages),
      (l.dailyMinutesGoal, minutesToday, goals.dailyMinutes),
      (l.monthlyBooksGoal, booksThisMonth, goals.booksPerMonth),
      (l.yearlyBooksGoal, booksThisYear, goals.booksPerYear),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.goalProgress,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: 'serif',
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            for (final (label, current, target) in goalsToShow) ...[
              Row(
                children: [
                  Expanded(child: Text(label)),
                  Text('$current / $target'),
                ],
              ),
              const SizedBox(height: 6),
              TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: 0,
                  end: target == 0
                      ? 0
                      : (current / target).clamp(0.0, 1.0),
                ),
                duration: const Duration(milliseconds: 420),
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatisticsError extends StatelessWidget {
  const _StatisticsError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(context.l10n.errorLoad),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: Text(context.l10n.retry)),
      ],
    ),
  );
}
