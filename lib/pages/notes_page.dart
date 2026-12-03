import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../core/l10n_ext.dart';
import '../models/book.dart';
import '../models/reading_note.dart';
import '../providers/auth_provider.dart';
import '../providers/read_data_provider.dart';

class NotesPage extends ConsumerStatefulWidget {
  const NotesPage({super.key, this.initialBookId});

  final String? initialBookId;

  @override
  ConsumerState<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends ConsumerState<NotesPage> {
  String? _bookFilter;
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _bookFilter = widget.initialBookId;
  }

  Future<void> _editNote(
    List<Book> books, {
    ReadingNote? note,
  }) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _NoteDialog(books: books, note: note),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.noteSaved)));
    }
  }

  Future<void> _deleteNote(ReadingNote note) async {
    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l.deleteNoteMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.close),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.delete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(readingNotesProvider.notifier).delete(note);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final isAuthenticated = ref.watch(isAuthenticatedProvider);
    return FutureBuilder<List<Book>>(
      future: ref.watch(booksProvider),
      builder: (context, booksSnapshot) {
        if (booksSnapshot.hasError) {
          return _NotesError(
            onRetry: () => ref.read(booksProvider.notifier).reload(),
          );
        }
        if (!booksSnapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final books = booksSnapshot.data!;
        return FutureBuilder<List<ReadingNote>>(
          future: ref.watch(readingNotesProvider),
          builder: (context, notesSnapshot) {
            if (notesSnapshot.hasError) {
              return _NotesError(
                onRetry: () =>
                    ref.read(readingNotesProvider.notifier).reload(),
              );
            }
            if (!notesSnapshot.hasData) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            final byId = {for (final book in books) book.id: book};
            final notes = notesSnapshot.data!
                .where(
                  (note) =>
                      (_bookFilter == null || note.bookId == _bookFilter) &&
                      (!_favoritesOnly || note.isFavorite),
                )
                .toList()
              ..sort((a, b) {
                if (a.isFavorite != b.isFavorite) {
                  return a.isFavorite ? -1 : 1;
                }
                return b.updatedAt.compareTo(a.updatedAt);
              });
            return Scaffold(
              appBar: AppBar(
                title: Text(l.notesTitle),
                actions: [
                  IconButton(
                    tooltip: isAuthenticated
                        ? l.addNote
                        : l.loginRequiredAction,
                    onPressed: !isAuthenticated || books.isEmpty
                        ? null
                        : () => _editNote(books),
                    icon: const Icon(Icons.add),
                  ),
                  const SizedBox(width: 8),
                ],
              ),
              body: SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    MediaQuery.sizeOf(context).width >= 900 ? 36 : 16,
                    18,
                    MediaQuery.sizeOf(context).width >= 900 ? 36 : 16,
                    24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 280),
                            child: DropdownButtonFormField<String?>(
                              isExpanded: true,
                              initialValue: _bookFilter,
                              decoration: InputDecoration(
                                labelText: l.selectBook,
                              ),
                              items: [
                                DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text(l.filterAll),
                                ),
                                for (final book in books)
                                  DropdownMenuItem<String?>(
                                    value: book.id,
                                    child: Text(
                                      book.title,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (value) =>
                                  setState(() => _bookFilter = value),
                            ),
                          ),
                          FilterChip(
                            selected: _favoritesOnly,
                            label: Text(l.favoriteNote),
                            avatar: const Icon(Icons.star_outline, size: 18),
                            onSelected: (value) =>
                                setState(() => _favoritesOnly = value),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Expanded(
                        child: books.isEmpty
                            ? _EmptyNotes(
                                message: l.emptyLibraryBody,
                                actionLabel: isAuthenticated
                                    ? l.navLibrary
                                    : l.signInOrCreate,
                                onAction: isAuthenticated
                                    ? () => context.go('/library')
                                    : () => context.go('/login'),
                              )
                            : notes.isEmpty
                            ? _EmptyNotes(
                                message: l.noNotes,
                                actionLabel: isAuthenticated
                                    ? l.addNote
                                    : l.signInOrCreate,
                                onAction: isAuthenticated
                                    ? () => _editNote(books)
                                    : () => context.go('/login'),
                              )
                            : LayoutBuilder(
                                builder: (context, constraints) {
                                  final wide = constraints.maxWidth >= 820;
                                  if (!wide) {
                                    return ListView.separated(
                                      itemCount: notes.length,
                                      separatorBuilder: (_, _) =>
                                          const SizedBox(height: 8),
                                      itemBuilder: (context, index) =>
                                          _NoteCard(
                                            note: notes[index],
                                            book: byId[notes[index].bookId],
                                            expandContent: false,
                                            onEdit: isAuthenticated
                                                ? () => _editNote(
                                                    books,
                                                    note: notes[index],
                                                  )
                                                : null,
                                            onDelete: isAuthenticated
                                                ? () =>
                                                    _deleteNote(notes[index])
                                                : null,
                                            onFavorite: isAuthenticated
                                                ? () => _toggleFavorite(
                                                    notes[index],
                                                  )
                                                : null,
                                          ),
                                    );
                                  }
                                  return GridView.builder(
                                    gridDelegate:
                                        const SliverGridDelegateWithMaxCrossAxisExtent(
                                          maxCrossAxisExtent: 400,
                                          mainAxisExtent: 260,
                                          crossAxisSpacing: 16,
                                          mainAxisSpacing: 16,
                                        ),
                                    itemCount: notes.length,
                                    itemBuilder: (context, index) => _NoteCard(
                                      note: notes[index],
                                      book: byId[notes[index].bookId],
                                      expandContent: true,
                                      onEdit: isAuthenticated
                                          ? () => _editNote(
                                              books,
                                              note: notes[index],
                                            )
                                          : null,
                                      onDelete: isAuthenticated
                                          ? () => _deleteNote(notes[index])
                                          : null,
                                      onFavorite: isAuthenticated
                                          ? () => _toggleFavorite(notes[index])
                                          : null,
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _toggleFavorite(ReadingNote note) async {
    try {
      await ref.read(readingNotesProvider.notifier).save(
            note.copyWith(
              isFavorite: !note.isFavorite,
              updatedAt: DateTime.now(),
            ),
          );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.errorGeneric)));
      }
    }
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({
    required this.note,
    required this.book,
    required this.expandContent,
    required this.onEdit,
    required this.onDelete,
    required this.onFavorite,
  });

  final ReadingNote note;
  final Book? book;
  final bool expandContent;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onFavorite;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    book?.title ?? l.navLibrary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: onFavorite != null
                      ? l.favoriteNote
                      : l.loginRequiredAction,
                  onPressed: onFavorite,
                  icon: Icon(
                    note.isFavorite ? Icons.star_rounded : Icons.star_outline,
                    color: note.isFavorite ? theme.colorScheme.tertiary : null,
                  ),
                ),
                if (onEdit != null || onDelete != null)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') onEdit?.call();
                      if (value == 'delete') onDelete?.call();
                    },
                    itemBuilder: (context) => [
                      if (onEdit != null)
                        PopupMenuItem(value: 'edit', child: Text(l.editNote)),
                      if (onDelete != null)
                        PopupMenuItem(value: 'delete', child: Text(l.delete)),
                    ],
                  ),
              ],
            ),
            Builder(
              builder: (context) {
                final body = InkWell(
                  onTap: onEdit,
                  child: Align(
                    alignment: AlignmentDirectional.topStart,
                    child: Text(
                      note.content,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(height: 1.4),
                    ),
                  ),
                );
                if (expandContent) return Expanded(child: body);
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: body,
                );
              },
            ),
            Row(
              children: [
                if (note.page != null) ...[
                  Expanded(
                    child: Text(
                      '${l.notePage}: ${note.page}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(width: 8),
                ] else
                  const Spacer(),
                Text(
                  DateFormat.yMMMd(
                    Localizations.localeOf(context).toLanguageTag(),
                  ).format(note.updatedAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteDialog extends ConsumerStatefulWidget {
  const _NoteDialog({required this.books, this.note});

  final List<Book> books;
  final ReadingNote? note;

  @override
  ConsumerState<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends ConsumerState<_NoteDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _content;
  late final TextEditingController _page;
  String? _bookId;
  bool _favorite = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final note = widget.note;
    _content = TextEditingController(text: note?.content ?? '');
    _page = TextEditingController(text: note?.page?.toString() ?? '');
    _bookId = note?.bookId ?? widget.books.first.id;
    _favorite = note?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _content.dispose();
    _page.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final selectedBook = widget.books.where((book) => book.id == _bookId);
    if (selectedBook.isEmpty) return;
    final old = widget.note;
    final now = DateTime.now();
    setState(() => _saving = true);
    try {
      await ref.read(readingNotesProvider.notifier).save(
            ReadingNote(
              id: old?.id ?? ref.read(readRepositoryProvider).newId(),
              bookId: selectedBook.first.id,
              content: _content.text.trim(),
              page: int.tryParse(_page.text.trim()),
              createdAt: old?.createdAt ?? now,
              updatedAt: now,
              isFavorite: _favorite,
            ),
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.note == null ? l.addNote : l.editNote),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _bookId,
                  decoration: InputDecoration(labelText: l.selectBook),
                  items: [
                    for (final book in widget.books)
                      DropdownMenuItem(
                        value: book.id,
                        child: Text(book.title, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (value) => setState(() => _bookId = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _content,
                  minLines: 4,
                  maxLines: 7,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l.noteContent,
                    alignLabelWithHint: true,
                  ),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? l.requiredField
                      : null,
                ),
                TextFormField(
                  controller: _page,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l.notePage),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) return null;
                    final page = int.tryParse(text);
                    final book = widget.books
                        .where((item) => item.id == _bookId)
                        .first;
                    return page == null ||
                            page < 1 ||
                            (book.totalPages > 0 && page > book.totalPages)
                        ? l.invalidPageRange
                        : null;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.favoriteNote),
                  value: _favorite,
                  onChanged: (value) => setState(() => _favorite = value),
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

class _EmptyNotes extends StatelessWidget {
  const _EmptyNotes({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.notes_rounded, size: 48),
        const SizedBox(height: 12),
        Text(message, textAlign: TextAlign.center),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: onAction,
          icon: const Icon(Icons.add),
          label: Text(actionLabel),
        ),
      ],
    ),
  );
}

class _NotesError extends StatelessWidget {
  const _NotesError({required this.onRetry});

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
