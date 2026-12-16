import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/book_genres.dart';
import '../core/l10n_ext.dart';
import '../models/book.dart';
import '../models/reading_note.dart';
import '../models/reading_session.dart';
import '../providers/auth_provider.dart';
import '../providers/read_data_provider.dart';
import '../widgets/book_widgets.dart';

class BookDetailPage extends ConsumerWidget {
  const BookDetailPage({super.key, required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final books = ref.watch(booksProvider);
    return FutureBuilder<List<Book>>(
      future: books,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _DetailError(
            onRetry: () => ref.read(booksProvider.notifier).reload(),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final matches = snapshot.data!.where((book) => book.id == bookId);
        if (matches.isEmpty) return const _DeletedBook();
        final book = matches.first;
        return FutureBuilder<List<ReadingSession>>(
          future: ref.watch(readingSessionsProvider),
          builder: (context, sessionsSnapshot) {
            if (sessionsSnapshot.hasError) {
              return _DetailError(
                onRetry: () =>
                    ref.read(readingSessionsProvider.notifier).reload(),
              );
            }
            if (!sessionsSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            return FutureBuilder<List<ReadingNote>>(
              future: ref.watch(readingNotesProvider),
              builder: (context, notesSnapshot) {
                if (notesSnapshot.hasError) {
                  return _DetailError(
                    onRetry: () =>
                        ref.read(readingNotesProvider.notifier).reload(),
                  );
                }
                if (!notesSnapshot.hasData) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                return _BookDetailContent(
                  book: book,
                  sessions: sessionsSnapshot.data!
                      .where((session) => session.bookId == book.id)
                      .toList(),
                  notes: notesSnapshot.data!
                      .where((note) => note.bookId == book.id)
                      .toList(),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _BookDetailContent extends ConsumerWidget {
  const _BookDetailContent({
    required this.book,
    required this.sessions,
    required this.notes,
  });

  final Book book;
  final List<ReadingSession> sessions;
  final List<ReadingNote> notes;

  Future<void> _updateProgress(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: '${book.currentPage}');
    final l = context.l10n;
    final page = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.updateProgress),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: l.bookCurrentPage,
            helperText: '${l.bookTotalPages}: ${book.totalPages}',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.close),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value == null ||
                  value < 0 ||
                  (book.totalPages > 0 && value > book.totalPages)) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l.invalidPageRange)),
                );
                return;
              }
              Navigator.pop(context, value);
            },
            child: Text(l.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (page == null) return;
    final now = DateTime.now();
    final complete = book.totalPages > 0 && page >= book.totalPages;
    final updated = book.copyWith(
      currentPage: page,
      status: complete
          ? BookStatus.completed
          : book.status == BookStatus.completed
          ? BookStatus.reading
          : book.status,
      startDate: page > 0 ? book.startDate ?? now : book.startDate,
      completedAt: complete ? book.completedAt ?? now : null,
      clearCompletedAt: !complete,
      updatedAt: now,
    );
    await ref.read(booksProvider.notifier).save(updated);
  }

  Future<void> _markCompleted(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    await ref.read(booksProvider.notifier).save(
          book.copyWith(
            currentPage: book.totalPages,
            status: BookStatus.completed,
            completedAt: book.completedAt ?? now,
            startDate: book.startDate ?? now,
            updatedAt: now,
          ),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sortedSessions = [...sessions]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final sortedNotes = [...notes]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final wide = MediaQuery.sizeOf(context).width >= 980;
    final description = book.description.trim();

    final compact = MediaQuery.sizeOf(context).width < 560;
    final detailsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookStatusBadge(status: book.status),
        const SizedBox(height: 14),
        Text(
          book.title,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          book.author,
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (book.edition.trim().isNotEmpty || book.category.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (book.edition.trim().isNotEmpty)
                Chip(
                  avatar: const Icon(Icons.auto_awesome_mosaic_outlined, size: 16),
                  label: Text(book.edition.trim()),
                  visualDensity: VisualDensity.compact,
                ),
              if (book.category.isNotEmpty)
                Chip(
                  label: Text(bookGenreLabel(l, book.category)),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
        if (book.rating != null) ...[
          const SizedBox(height: 8),
          Text(
            '${'★' * book.rating!.round()}${'☆' * (5 - book.rating!.round())}',
            style: TextStyle(
              color: theme.colorScheme.tertiary,
              fontSize: 20,
            ),
          ),
        ],
        const SizedBox(height: 20),
        BookProgress(book: book),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            Tooltip(
              message: isAuthenticated ? '' : l.loginRequiredAction,
              child: FilledButton.icon(
                onPressed: isAuthenticated
                    ? () => context.go(
                        Uri(
                          path: '/reading',
                          queryParameters: {'bookId': book.id},
                        ).toString(),
                      )
                    : null,
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(l.startReading),
              ),
            ),
            Tooltip(
              message: isAuthenticated ? '' : l.loginRequiredAction,
              child: OutlinedButton.icon(
                onPressed: isAuthenticated
                    ? () => _updateProgress(context, ref)
                    : null,
                icon: const Icon(Icons.edit_note_rounded),
                label: Text(l.updateProgress),
              ),
            ),
            Tooltip(
              message: isAuthenticated ? '' : l.loginRequiredAction,
              child: OutlinedButton.icon(
                onPressed: isAuthenticated
                    ? () => context.push('/book/${book.id}/edit')
                    : null,
                icon: const Icon(Icons.edit_rounded),
                label: Text(l.editBook),
              ),
            ),
            if (book.status != BookStatus.completed)
              Tooltip(
                message: isAuthenticated ? '' : l.loginRequiredAction,
                child: TextButton.icon(
                  onPressed: isAuthenticated
                      ? () => _markCompleted(context, ref)
                      : null,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(l.statusCompletedBook),
                ),
              ),
          ],
        ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            description,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
          ),
        ],
      ],
    );

    final overview = Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 18 : 24),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: SizedBox(width: 140, child: BookCover(book: book)),
                  ),
                  const SizedBox(height: 18),
                  detailsColumn,
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: wide ? 220 : 140, child: BookCover(book: book)),
                  const SizedBox(width: 24),
                  Expanded(child: detailsColumn),
                ],
              ),
      ),
    );

    final sessionsPanel = _DetailPanel(
      title: l.readingHistory,
      action: IconButton(
        tooltip: isAuthenticated ? l.startReading : l.loginRequiredAction,
        onPressed: isAuthenticated
            ? () => context.go(
                Uri(
                  path: '/reading',
                  queryParameters: {'bookId': book.id},
                ).toString(),
              )
            : null,
        icon: const Icon(Icons.add),
      ),
      child: sortedSessions.isEmpty
          ? Text(l.noReadingHistory)
          : Column(
              children: [
                for (final session in sortedSessions.take(8))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.auto_stories_outlined),
                    title: Text(
                      '${DateFormat.yMMMd(locale).format(session.createdAt)} · '
                      '${session.durationMinutes} ${l.minutes}',
                    ),
                    subtitle: Text(
                      session.pagesRead > 0
                          ? l.pageRange(
                              session.startPage!,
                              session.endPage!,
                              book.totalPages,
                            )
                          : session.notes,
                    ),
                  ),
              ],
            ),
    );

    final notesPanel = _DetailPanel(
      title: l.readingNotes,
      action: IconButton(
        tooltip: isAuthenticated ? l.addNote : l.loginRequiredAction,
        onPressed: isAuthenticated
            ? () => context.push(
                Uri(
                  path: '/notes',
                  queryParameters: {'bookId': book.id},
                ).toString(),
              )
            : null,
        icon: const Icon(Icons.add),
      ),
      child: sortedNotes.isEmpty
          ? Text(l.noNotes)
          : Column(
              children: [
                for (final note in sortedNotes.take(4))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      note.isFavorite ? Icons.star_rounded : Icons.notes,
                      color: note.isFavorite
                          ? theme.colorScheme.tertiary
                          : null,
                    ),
                    title: Text(
                      note.content,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: note.page == null
                        ? null
                        : Text('${l.notePage}: ${note.page}'),
                    onTap: () => context.push(
                      Uri(
                        path: '/notes',
                        queryParameters: {'bookId': book.id},
                      ).toString(),
                    ),
                  ),
                if (sortedNotes.length > 4)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () => context.push(
                        Uri(
                          path: '/notes',
                          queryParameters: {'bookId': book.id},
                        ).toString(),
                      ),
                      child: Text(l.notesTitle),
                    ),
                  ),
              ],
            ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/library'),
        ),
        title: Text(book.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: isAuthenticated ? l.editBook : l.loginRequiredAction,
            onPressed: isAuthenticated
                ? () => context.push('/book/${book.id}/edit')
                : null,
            icon: const Icon(Icons.edit_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(wide ? 36 : 16, 20, wide ? 36 : 16, 36),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                overview,
                const SizedBox(height: 18),
                if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: sessionsPanel),
                      const SizedBox(width: 18),
                      Expanded(child: notesPanel),
                    ],
                  )
                else ...[
                  sessionsPanel,
                  const SizedBox(height: 16),
                  notesPanel,
                ],
                const SizedBox(height: 12),
                Text(
                  [
                    if (book.startDate != null)
                      '${l.bookStartDate}: ${DateFormat.yMMMd(locale).format(book.startDate!)}',
                    if (book.completedAt != null)
                      '${l.bookCompletedAt}: ${DateFormat.yMMMd(locale).format(book.completedAt!)}',
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailPanel extends StatelessWidget {
  const _DetailPanel({
    required this.title,
    required this.child,
    this.action,
  });

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontFamily: 'serif',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    ),
  );
}

class _DetailError extends StatelessWidget {
  const _DetailError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(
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

class _DeletedBook extends StatelessWidget {
  const _DeletedBook();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(child: Text(context.l10n.noBooksMatch)),
  );
}