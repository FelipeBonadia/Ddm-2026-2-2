import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/l10n_ext.dart';
import '../models/book.dart';
import '../models/reading_session.dart';
import '../providers/auth_provider.dart';
import '../providers/read_data_provider.dart';
import '../providers/reading_timer_provider.dart';
import '../widgets/book_widgets.dart';

class ReadingPage extends ConsumerStatefulWidget {
  const ReadingPage({super.key, this.initialBookId});

  final String? initialBookId;

  @override
  ConsumerState<ReadingPage> createState() => _ReadingPageState();
}

class _ReadingPageState extends ConsumerState<ReadingPage> {
  String? _selectedBookId;

  @override
  void initState() {
    super.initState();
    _selectedBookId = widget.initialBookId;
  }

  Future<void> _openSessionForm(
    Book book, {
    required int initialDurationMinutes,
    bool resetTimerOnSave = false,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _SessionDialog(
        book: book,
        initialDurationMinutes: initialDurationMinutes,
      ),
    );
    if (saved == true && mounted) {
      if (resetTimerOnSave) ref.read(readingTimerProvider.notifier).reset();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.sessionSaved)));
    }
  }

  Future<void> _finish(Book book) async {
    final seconds = ref.read(readingTimerProvider.notifier).stopForLogging();
    await _openSessionForm(
      book,
      initialDurationMinutes: (seconds / 60).ceil().clamp(1, 1440),
      resetTimerOnSave: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    final timer = ref.watch(readingTimerProvider);
    return FutureBuilder<List<Book>>(
      future: ref.watch(booksProvider),
      builder: (context, booksSnapshot) {
        if (booksSnapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.errorLoad),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => ref.read(booksProvider.notifier).reload(),
                  child: Text(l.retry),
                ),
              ],
            ),
          );
        }
        if (!booksSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final books = booksSnapshot.data!;
        if (books.isEmpty) {
          return _NoReadingBooks(
            onOpenLibrary: isAuthenticated ? () => context.go('/library') : null,
            onLogin: () => context.go('/login'),
          );
        }
        final selected = books.where((book) => book.id == _selectedBookId);
        final timerBook = books.where((book) => book.id == timer.bookId);
        final book = selected.isNotEmpty
            ? selected.first
            : timerBook.isNotEmpty
            ? timerBook.first
            : books.firstWhere(
                (item) => item.status == BookStatus.reading,
                orElse: () => books.first,
              );
        if (_selectedBookId != book.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _selectedBookId = book.id);
          });
        }

        return FutureBuilder<List<ReadingSession>>(
          future: ref.watch(readingSessionsProvider),
          builder: (context, sessionsSnapshot) {
            if (sessionsSnapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(l.errorLoad),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () =>
                            ref.read(readingSessionsProvider.notifier).reload(),
                        child: Text(l.retry),
                      ),
                    ],
                  ),
                );
            }
            if (!sessionsSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            return _ReadingContent(
              book: book,
              books: books,
              sessions: sessionsSnapshot.data!,
              elapsedSeconds: timer.elapsedSeconds,
              isRunning: timer.isRunning,
              isAuthenticated: isAuthenticated,
              onBookChanged: (id) {
                if (id == null) return;
                if (timer.elapsedSeconds > 0 && timer.bookId != id) {
                  ref.read(readingTimerProvider.notifier).reset();
                }
                setState(() => _selectedBookId = id);
              },
              onStart: () =>
                  ref.read(readingTimerProvider.notifier).start(book.id),
              onPause: () =>
                  ref.read(readingTimerProvider.notifier).pause(),
              onFinish: () => _finish(book),
              onManual: () => _openSessionForm(
                book,
                initialDurationMinutes: 15,
              ),
            );
          },
        );
      },
    );
  }
}

class _ReadingContent extends StatelessWidget {
  const _ReadingContent({
    required this.book,
    required this.books,
    required this.sessions,
    required this.elapsedSeconds,
    required this.isRunning,
    required this.isAuthenticated,
    required this.onBookChanged,
    required this.onStart,
    required this.onPause,
    required this.onFinish,
    required this.onManual,
  });

  final Book book;
  final List<Book> books;
  final List<ReadingSession> sessions;
  final int elapsedSeconds;
  final bool isRunning;
  final bool isAuthenticated;
  final ValueChanged<String?> onBookChanged;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onFinish;
  final VoidCallback onManual;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final bookSessions = sessions
        .where((session) => session.bookId == book.id && session.completed)
        .toList();
    final hours = elapsedSeconds ~/ 3600;
    final minutes = (elapsedSeconds % 3600) ~/ 60;
    final seconds = elapsedSeconds % 60;

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1000;
        final controls = Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.readTimerTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontFamily: 'serif',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: book.id,
                  decoration: InputDecoration(
                    labelText: l.selectBook,
                    prefixIcon: const Icon(Icons.menu_book_outlined),
                  ),
                  items: [
                    for (final item in books)
                      DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          item.title,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: isRunning ? null : onBookChanged,
                ),
                const SizedBox(height: 24),
                Center(
                  child: SizedBox(
                    width: 252,
                    height: 252,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(
                              begin: 0,
                              end: (elapsedSeconds % 3600) / 3600,
                            ),
                            duration: const Duration(milliseconds: 350),
                            builder: (context, value, _) =>
                                CircularProgressIndicator(
                                  value: value,
                                  strokeWidth: 9,
                                  strokeCap: StrokeCap.round,
                                  backgroundColor: theme
                                      .colorScheme
                                      .surfaceContainerHighest,
                                ),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isRunning
                                  ? Icons.auto_stories_rounded
                                  : Icons.menu_book_rounded,
                              size: 30,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${hours.toString().padLeft(2, '0')}:'
                              '${minutes.toString().padLeft(2, '0')}:'
                              '${seconds.toString().padLeft(2, '0')}',
                              style: theme.textTheme.displaySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(l.timerElapsed),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                if (!isAuthenticated) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            l.readOnlyNotice,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    Tooltip(
                      message: isAuthenticated ? '' : l.loginRequiredAction,
                      child: FilledButton.icon(
                        onPressed: !isAuthenticated
                            ? null
                            : isRunning
                            ? onPause
                            : onStart,
                        icon: Icon(isRunning ? Icons.pause : Icons.play_arrow),
                        label: Text(
                          isRunning
                              ? l.pauseReading
                              : elapsedSeconds > 0
                              ? l.resumeReading
                              : l.startReading,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: isAuthenticated ? '' : l.loginRequiredAction,
                      child: OutlinedButton.icon(
                        onPressed: !isAuthenticated || elapsedSeconds == 0
                            ? null
                            : onFinish,
                        icon: const Icon(Icons.stop_circle_outlined),
                        label: Text(l.finishReading),
                      ),
                    ),
                    Tooltip(
                      message: isAuthenticated ? '' : l.loginRequiredAction,
                      child: TextButton.icon(
                        onPressed: !isAuthenticated || isRunning
                            ? null
                            : onManual,
                        icon: const Icon(Icons.edit_note_rounded),
                        label: Text(l.manualSession),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        final selectedBook = Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                SizedBox(width: 92, child: BookCover(book: book)),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BookStatusBadge(status: book.status),
                      const SizedBox(height: 10),
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontFamily: 'serif',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.edition.trim().isEmpty
                            ? book.author
                            : '${book.author} · ${book.edition.trim()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 14),
                      BookProgress(book: book),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );

        final history = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.readingHistory,
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: 'serif',
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (bookSessions.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Text(l.noReadingHistory),
                ),
              )
            else
              for (final session in bookSessions.take(8))
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.history_rounded),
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
                          : session.notes.isNotEmpty
                          ? session.notes
                          : l.sessionNotes,
                    ),
                  ),
                ),
          ],
        );

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(wide ? 32 : 18, 24, wide ? 32 : 18, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.navReading,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontFamily: 'serif',
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: controls),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          selectedBook,
                          const SizedBox(height: 20),
                          history,
                        ],
                      ),
                    ),
                  ],
                )
              else ...[
                controls,
                const SizedBox(height: 16),
                selectedBook,
                const SizedBox(height: 24),
                history,
              ],
            ],
          ),
        );
      },
    );
  }
}

class _SessionDialog extends ConsumerStatefulWidget {
  const _SessionDialog({
    required this.book,
    required this.initialDurationMinutes,
  });

  final Book book;
  final int initialDurationMinutes;

  @override
  ConsumerState<_SessionDialog> createState() => _SessionDialogState();
}

class _SessionDialogState extends ConsumerState<_SessionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _duration;
  late final TextEditingController _startPage;
  late final TextEditingController _endPage;
  late final TextEditingController _notes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _duration = TextEditingController(
      text: '${widget.initialDurationMinutes}',
    );
    final canSuggestNextPage =
        widget.book.totalPages > 0 &&
        widget.book.currentPage < widget.book.totalPages;
    _startPage = TextEditingController(
      text: canSuggestNextPage ? '${widget.book.currentPage + 1}' : '',
    );
    _endPage = TextEditingController();
    _notes = TextEditingController();
  }

  @override
  void dispose() {
    _duration.dispose();
    _startPage.dispose();
    _endPage.dispose();
    _notes.dispose();
    super.dispose();
  }

  String? _validateStartPage(String? _) {
    final l = context.l10n;
    final startText = _startPage.text.trim();
    final endText = _endPage.text.trim();
    if (startText.isEmpty && endText.isEmpty) return null;
    if (widget.book.totalPages <= 0) return l.totalPagesRequiredForRange;
    if (startText.isEmpty) return l.bothPagesRequired;
    final start = int.tryParse(startText);
    if (start == null || start <= widget.book.currentPage) {
      return l.startPageAfterCurrent(widget.book.currentPage);
    }
    if (start > widget.book.totalPages) {
      return l.endPageWithinTotal(widget.book.totalPages);
    }
    return null;
  }

  String? _validateEndPage(String? _) {
    final l = context.l10n;
    final startText = _startPage.text.trim();
    final endText = _endPage.text.trim();
    if (startText.isEmpty && endText.isEmpty) return null;
    if (widget.book.totalPages <= 0) return l.totalPagesRequiredForRange;
    if (endText.isEmpty) return l.bothPagesRequired;
    final end = int.tryParse(endText);
    final start = int.tryParse(startText);
    if (end == null || (start != null && end <= start)) {
      return l.endPageAfterStart;
    }
    if (end > widget.book.totalPages) {
      return l.endPageWithinTotal(widget.book.totalPages);
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l = context.l10n;
    setState(() => _saving = true);
    final start = int.tryParse(_startPage.text.trim());
    final end = int.tryParse(_endPage.text.trim());
    final session = ReadingSession(
      id: ref.read(readRepositoryProvider).newId(),
      bookId: widget.book.id,
      startPage: start,
      endPage: end,
      durationMinutes: int.parse(_duration.text.trim()),
      completed: true,
      createdAt: DateTime.now(),
      notes: _notes.text.trim(),
    );
    try {
      await ref.read(readingSessionsProvider.notifier).record(session);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.finishReading),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    widget.book.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    widget.book.totalPages > 0
                        ? '${l.bookCurrentPage}: ${widget.book.currentPage} · '
                            '${l.bookTotalPages}: ${widget.book.totalPages}'
                        : l.totalPagesRequiredForRange,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _duration,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l.durationMinutes),
                  validator: (value) {
                    final minutes = int.tryParse((value ?? '').trim());
                    return minutes == null || minutes < 1 || minutes > 1440
                        ? l.invalidGoal
                        : null;
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _startPage,
                        keyboardType: TextInputType.number,
                        enabled: widget.book.totalPages > 0,
                        decoration: InputDecoration(
                          labelText: l.startPage,
                          errorMaxLines: 2,
                        ),
                        validator: _validateStartPage,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _endPage,
                        keyboardType: TextInputType.number,
                        enabled: widget.book.totalPages > 0,
                        decoration: InputDecoration(
                          labelText: l.endPage,
                          errorMaxLines: 2,
                        ),
                        validator: _validateEndPage,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _notes,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: InputDecoration(labelText: l.sessionNotes),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: Text(l.close),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l.save),
        ),
      ],
    );
  }
}

class _NoReadingBooks extends StatelessWidget {
  const _NoReadingBooks({required this.onOpenLibrary, required this.onLogin});

  final VoidCallback? onOpenLibrary;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_stories_outlined, size: 52),
          const SizedBox(height: 14),
          Text(
            context.l10n.noBookAvailable,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          if (onOpenLibrary != null)
            FilledButton.tonalIcon(
              onPressed: onOpenLibrary,
              icon: const Icon(Icons.shelves),
              label: Text(context.l10n.navLibrary),
            )
          else
            FilledButton.icon(
              onPressed: onLogin,
              icon: const Icon(Icons.login_rounded),
              label: Text(context.l10n.signInOrCreate),
            ),
        ],
      ),
    ),
  );
}
