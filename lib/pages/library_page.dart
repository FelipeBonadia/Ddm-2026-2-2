import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/book_genres.dart';
import '../core/l10n_ext.dart';
import '../models/book.dart';
import '../providers/auth_provider.dart';
import '../providers/read_data_provider.dart';
import '../widgets/book_widgets.dart';

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key});

  @override
  ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  final _search = TextEditingController();
  BookStatus? _status;
  String? _category;
  String _sort = 'newest';
  bool _grid = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Book> _visibleBooks(List<Book> books) {
    final query = _search.text.trim().toLowerCase();
    final visible = books.where((book) {
      final matchesQuery = query.isEmpty ||
          book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query);
      return matchesQuery &&
          (_status == null || book.status == _status) &&
          (_category == null || book.category == _category);
    }).toList();
    switch (_sort) {
      case 'title':
        visible.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case 'author':
        visible.sort(
          (a, b) => a.author.toLowerCase().compareTo(b.author.toLowerCase()),
        );
      case 'progress':
        visible.sort((a, b) => b.progress.compareTo(a.progress));
      default:
        visible.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return visible;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    return FutureBuilder<List<Book>>(
      future: ref.watch(booksProvider),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _LibraryMessage(
            icon: Icons.cloud_off_outlined,
            message: l.errorLoad,
            action: FilledButton(
              onPressed: () => ref.read(booksProvider.notifier).reload(),
              child: Text(l.retry),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final books = snapshot.data!;
        final visible = _visibleBooks(books);
        final categories = books
            .map((book) => book.category.trim())
            .where((category) => category.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

        return Padding(
          padding: EdgeInsets.fromLTRB(
            MediaQuery.sizeOf(context).width >= 920 ? 32 : 16,
            20,
            MediaQuery.sizeOf(context).width >= 920 ? 32 : 16,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.navLibrary,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${books.length} ${l.navLibrary.toLowerCase()}',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.gridView,
                    onPressed: () => setState(() => _grid = true),
                    isSelected: _grid,
                    icon: const Icon(Icons.grid_view_rounded),
                  ),
                  IconButton(
                    tooltip: l.listView,
                    onPressed: () => setState(() => _grid = false),
                    isSelected: !_grid,
                    icon: const Icon(Icons.view_list_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: l.searchBooks,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l.close,
                                onPressed: () {
                                  _search.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: DropdownButtonFormField<BookStatus?>(
                      isExpanded: true,
                      initialValue: _status,
                      decoration: InputDecoration(labelText: l.statusFilter),
                      items: [
                        DropdownMenuItem<BookStatus?>(
                          value: null,
                          child: Text(l.filterAll, overflow: TextOverflow.ellipsis),
                        ),
                        for (final status in BookStatus.values)
                          DropdownMenuItem<BookStatus?>(
                            value: status,
                            child: Text(
                              bookStatusLabel(l, status),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _status = value),
                    ),
                  ),
                  SizedBox(
                    width: 190,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _category,
                      decoration: InputDecoration(labelText: l.categoryFilter),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            l.allCategories,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        for (final category in categories)
                          DropdownMenuItem<String?>(
                            value: category,
                            child: Text(
                              bookGenreLabel(l, category),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => _category = value),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _sort,
                      decoration: InputDecoration(labelText: l.sortBy),
                      items: [
                        DropdownMenuItem(
                          value: 'newest',
                          child: Text(
                            l.sortNewest,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'title',
                          child: Text(
                            l.sortTitle,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'author',
                          child: Text(
                            l.sortAuthor,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'progress',
                          child: Text(
                            l.sortProgress,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _sort = value);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: books.isEmpty
                    ? _LibraryMessage(
                        icon: Icons.auto_stories_outlined,
                        message: l.emptyLibraryTitle,
                        detail: l.emptyLibraryBody,
                        action: isAuthenticated
                            ? null
                            : FilledButton.icon(
                                onPressed: () => context.go('/login'),
                                icon: const Icon(Icons.login_rounded),
                                label: Text(l.signInOrCreate),
                              ),
                      )
                    : visible.isEmpty
                    ? _LibraryMessage(
                        icon: Icons.search_off_rounded,
                        message: l.noBooksMatch,
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          if (!_grid) {
                            return ListView.separated(
                              itemCount: visible.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (context, index) => _BookListTile(
                                book: visible[index],
                                onTap: () => context.push(
                                  '/book/${visible[index].id}',
                                ),
                              ),
                            );
                          }
                          final columns = constraints.maxWidth < 520
                              ? 2
                              : constraints.maxWidth < 760
                              ? 3
                              : constraints.maxWidth < 1080
                              ? 4
                              : (constraints.maxWidth / 190).floor().clamp(
                                  5,
                                  8,
                                );
                          final textScale = MediaQuery.textScalerOf(
                            context,
                          ).scale(1.0).clamp(1.0, 1.45);
                          final itemWidth =
                              (constraints.maxWidth - (columns - 1) * 18) /
                              columns;
                          final coverHeight = itemWidth * 1.35;
                          final extent = coverHeight + 105 * textScale;
                          return GridView.builder(
                            itemCount: visible.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  crossAxisSpacing: 18,
                                  mainAxisSpacing: 22,
                                  mainAxisExtent: extent,
                                ),
                            itemBuilder: (context, index) {
                              final book = visible[index];
                              return _BookGridCard(
                                key: ValueKey(book.id),
                                book: book,
                                onTap: () => context.push('/book/${book.id}'),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BookGridCard extends StatelessWidget {
  const _BookGridCard({
    super.key,
    required this.book,
    required this.onTap,
  });

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '${book.title}, ${book.author}',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: BookCover(book: book),
            ),
            const SizedBox(height: 9),
            Text(
              book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              book.edition.trim().isEmpty
                  ? book.author
                  : '${book.author} · ${book.edition.trim()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 7),
            BookProgress(book: book, compact: true),
          ],
        ),
      ),
    );
  }
}

class _BookListTile extends StatelessWidget {
  const _BookListTile({required this.book, required this.onTap});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final subtitle = book.edition.trim().isEmpty
        ? book.author
        : '${book.author} · ${book.edition.trim()}';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 660;
              if (compact) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 60, child: BookCover(book: book)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  book.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 8),
                              BookStatusBadge(status: book.status),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: 8),
                          BookProgress(book: book, compact: true),
                          if (book.totalPages > 0) ...[
                            const SizedBox(height: 4),
                            Text(
                              '${book.currentPage} / ${book.totalPages} ${l.bookTotalPages.toLowerCase()}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Row(
                children: [
                  SizedBox(width: 56, child: BookCover(book: book)),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                        if (book.category.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            bookGenreLabel(l, book.category),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  BookStatusBadge(status: book.status),
                  const SizedBox(width: 20),
                  SizedBox(
                    width: 170,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        BookProgress(book: book, compact: true),
                        if (book.totalPages > 0) ...[
                          const SizedBox(height: 5),
                          Text(
                            '${book.currentPage} / ${book.totalPages} ${l.bookTotalPages.toLowerCase()}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LibraryMessage extends StatelessWidget {
  const _LibraryMessage({
    required this.icon,
    required this.message,
    this.detail,
    this.action,
  });

  final IconData icon;
  final String message;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: scheme.primary),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: 'serif',
                fontWeight: FontWeight.w700,
              ),
            ),
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(
                detail!,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
