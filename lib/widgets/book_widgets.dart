import 'package:flutter/material.dart';

import '../core/book_genres.dart';
import '../core/l10n_ext.dart';
import '../models/book.dart';

class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.book,
    this.fit = BoxFit.cover,
    this.showTitle = true,
  });

  final Book book;
  final BoxFit fit;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final url = book.coverUrl?.trim() ?? '';
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: url.isEmpty
            ? _Placeholder(book: book)
            : Image.network(
                url,
                fit: fit,
                errorBuilder: (context, error, stackTrace) =>
                    _Placeholder(book: book),
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return ColoredBox(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.book});

  final Book book;

  static const _palettes = [
    (Color(0xFF7B3F2E), Color(0xFFB36246)),
    (Color(0xFF284B3C), Color(0xFF477560)),
    (Color(0xFF233853), Color(0xFF3E5E84)),
    (Color(0xFF533352), Color(0xFF7D507B)),
    (Color(0xFF6E4F24), Color(0xFF9E7439)),
    (Color(0xFF264D57), Color(0xFF427785)),
  ];

  @override
  Widget build(BuildContext context) {
    final seed = book.id.codeUnits.fold<int>(
      book.title.length * 17,
      (hash, unit) => hash * 31 + unit,
    );
    final palette = _palettes[seed.abs() % _palettes.length];
    const foreground = Color(0xFFFBF6EE);
    const muted = Color(0xFFDDE3DC);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.$1, palette.$2],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 8,
            child: ColoredBox(color: Colors.black.withValues(alpha: 0.16)),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 90 || constraints.maxHeight < 135) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.only(left: 6),
                    child: Icon(
                      Icons.menu_book_rounded,
                      size: 24,
                      color: foreground,
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 18,
                          color: foreground,
                        ),
                        if (book.category.trim().isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              bookGenreLabel(
                                context.l10n,
                                book.category,
                              ).toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: muted,
                                    letterSpacing: 0.8,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const Spacer(),
                    Flexible(
                      flex: 4,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Flexible(
                            child: Text(
                              book.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(
                                    fontFamily: 'serif',
                                    fontWeight: FontWeight.w700,
                                    color: foreground,
                                    height: 1.2,
                                  ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book.author,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: foreground.withValues(alpha: 0.85),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class BookProgress extends StatelessWidget {
  const BookProgress({super.key, required this.book, this.compact = false});

  final Book book;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.progressLabel,
                style: theme.textTheme.labelLarge,
              ),
            ),
            Text(
              '${(book.progress * 100).round()}%',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: book.progress),
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: value,
              minHeight: compact ? 5 : 8,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
        if (!compact && book.totalPages > 0) ...[
          const SizedBox(height: 6),
          Text(
            '${book.currentPage} / ${book.totalPages}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

String bookStatusLabel(AppLocalizations l, BookStatus status) => switch (
  status
) {
  BookStatus.wantToRead => l.statusWantToRead,
  BookStatus.reading => l.statusReadingBook,
  BookStatus.paused => l.statusPausedBook,
  BookStatus.completed => l.statusCompletedBook,
  BookStatus.abandoned => l.statusAbandonedBook,
};

class BookStatusBadge extends StatelessWidget {
  const BookStatusBadge({super.key, required this.status});

  final BookStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (status) {
      BookStatus.wantToRead => scheme.secondary,
      BookStatus.reading => scheme.primary,
      BookStatus.paused => scheme.tertiary,
      BookStatus.completed => scheme.primary,
      BookStatus.abandoned => scheme.onSurfaceVariant,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          bookStatusLabel(context.l10n, status),
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
