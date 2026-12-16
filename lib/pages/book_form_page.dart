import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/book_genres.dart';
import '../core/l10n_ext.dart';
import '../models/book.dart';
import '../providers/read_data_provider.dart';
import '../widgets/book_widgets.dart';

class BookFormPage extends ConsumerWidget {
  const BookFormPage({super.key, this.bookId});

  final String? bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (bookId == null) return const _BookEditor();
    return FutureBuilder<List<Book>>(
      future: ref.watch(booksProvider),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _FormLoadError(
            onRetry: () => ref.read(booksProvider.notifier).reload(),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final matches = snapshot.data!.where((item) => item.id == bookId);
        final book = matches.isEmpty ? null : matches.first;
        if (book == null) return _FormLoadError(onRetry: context.pop);
        return _BookEditor(book: book);
      },
    );
  }
}

class _BookEditor extends ConsumerStatefulWidget {
  const _BookEditor({this.book});

  final Book? book;

  @override
  ConsumerState<_BookEditor> createState() => _BookEditorState();
}

class _BookEditorState extends ConsumerState<_BookEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _author;
  late final TextEditingController _edition;
  late final TextEditingController _cover;
  late final TextEditingController _totalPages;
  late final TextEditingController _currentPage;
  late final TextEditingController _customGenre;
  late final TextEditingController _description;
  late BookStatus _status;
  late BookGenre _genre;
  late int? _rating;
  DateTime? _startDate;
  bool _saving = false;

  Book? get _book => widget.book;

  @override
  void initState() {
    super.initState();
    final book = _book;
    _title = TextEditingController(text: book?.title ?? '');
    _author = TextEditingController(text: book?.author ?? '');
    _edition = TextEditingController(text: book?.edition ?? '');
    _cover = TextEditingController(text: book?.coverUrl ?? '');
    _totalPages = TextEditingController(
      text: book == null || book.totalPages <= 0 ? '' : '${book.totalPages}',
    );
    _currentPage = TextEditingController(
      text: book == null ? '0' : '${book.currentPage}',
    );
    _genre = bookGenreFromValue(book?.category) ?? BookGenre.fiction;
    _customGenre = TextEditingController(
      text:
          _genre == BookGenre.other &&
              book?.category.trim().toLowerCase() != 'other'
          ? book?.category ?? ''
          : '',
    );
    _description = TextEditingController(text: book?.description ?? '');
    _status = book?.status ?? BookStatus.wantToRead;
    _rating = book?.rating?.round();
    _startDate = book?.startDate;
  }

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _edition.dispose();
    _cover.dispose();
    _totalPages.dispose();
    _currentPage.dispose();
    _customGenre.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    setState(() => _saving = true);
    try {
      final now = DateTime.now();
      final old = _book;
      final totalText = _totalPages.text.trim();
      final totalPages = totalText.isEmpty ? 0 : int.parse(totalText);
      final currentText = _currentPage.text.trim();
      final rawCurrent = currentText.isEmpty ? 0 : int.parse(currentText);
      final currentPage = _status == BookStatus.completed
          ? totalPages
          : totalPages == 0
          ? rawCurrent
          : rawCurrent.clamp(0, totalPages);
      final startsReading =
          _status == BookStatus.reading || _status == BookStatus.completed;
      final completedAt = _status == BookStatus.completed
          ? old?.completedAt ?? now
          : null;
      final book = Book(
        id: old?.id ?? ref.read(booksProvider.notifier).newId(),
        title: _title.text.trim(),
        author: _author.text.trim(),
        edition: _edition.text.trim(),
        coverUrl: _cover.text.trim().isEmpty ? null : _cover.text.trim(),
        totalPages: totalPages,
        currentPage: currentPage,
        category: _genre == BookGenre.other
            ? _customGenre.text.trim()
            : _genre.name,
        description: _description.text.trim(),
        status: _status,
        rating: _rating?.toDouble(),
        startDate:
            _startDate ??
            (startsReading ? old?.startDate ?? now : old?.startDate),
        completedAt: completedAt,
        createdAt: old?.createdAt ?? now,
        updatedAt: now,
      );
      await ref.read(booksProvider.notifier).save(book);
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(l.bookSaved)));
      // Mantém a tela anterior na pilha, para o botão voltar funcionar.
      if (old != null && context.canPop()) {
        context.pop();
      } else {
        context.pushReplacement('/book/${book.id}');
      }
    } catch (error) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final book = _book;
    if (book == null) return;
    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteBookTitle),
        content: Text(l.deleteBookMessage),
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
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(booksProvider.notifier).delete(book);
      if (mounted) context.go('/library');
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.errorGeneric)));
      }
      rethrow;
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year + 10),
    );
    if (selected != null) setState(() => _startDate = selected);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final bookPreview = Book(
      id: _book?.id ?? 'preview',
      title: _title.text.isEmpty ? l.bookTitle : _title.text,
      author: _author.text.isEmpty ? l.bookAuthor : _author.text,
      edition: _edition.text,
      coverUrl: _cover.text,
      totalPages: int.tryParse(_totalPages.text) ?? 0,
      currentPage: int.tryParse(_currentPage.text) ?? 0,
      category: _genre == BookGenre.other ? _customGenre.text : _genre.name,
      description: _description.text,
      status: _status,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_book == null ? l.addBook : l.editBook),
        actions: [
          if (_book != null)
            IconButton(
              tooltip: l.delete,
              onPressed: _saving ? null : _delete,
              icon: const Icon(Icons.delete_outline),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            final form = Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _title,
                    maxLength: 160,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l.bookTitle,
                      prefixIcon: const Icon(Icons.title),
                    ),
                    validator: (value) =>
                        (value ?? '').trim().isEmpty ? l.requiredField : null,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _author,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l.bookAuthor,
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    validator: (value) =>
                        (value ?? '').trim().isEmpty ? l.requiredField : null,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _edition,
                    maxLength: 80,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l.bookEdition,
                      prefixIcon: const Icon(
                        Icons.auto_awesome_mosaic_outlined,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _totalPages,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText:
                                '${l.bookTotalPages} (${l.optional.toLowerCase()})',
                          ),
                          validator: (value) {
                            final text = (value ?? '').trim();
                            if (text.isEmpty) return null;
                            final pages = int.tryParse(text);
                            if (pages == null || pages < 1 || pages > 1000000) {
                              return l.invalidPageRange;
                            }
                            final current =
                                int.tryParse(_currentPage.text.trim()) ?? 0;
                            if (_status != BookStatus.completed &&
                                (current < 0 || current > pages)) {
                              return l.invalidPageRange;
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _currentPage,
                          keyboardType: TextInputType.number,
                          enabled: _status != BookStatus.completed,
                          decoration: InputDecoration(
                            labelText: l.bookCurrentPage,
                          ),
                          validator: (value) {
                            if (_status == BookStatus.completed) return null;
                            final text = (value ?? '').trim();
                            if (text.isEmpty) return null;
                            final current = int.tryParse(text);
                            if (current == null || current < 0) {
                              return l.invalidPageRange;
                            }
                            final totalText = _totalPages.text.trim();
                            if (totalText.isNotEmpty) {
                              final total = int.tryParse(totalText) ?? 0;
                              if (current > total) return l.invalidPageRange;
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<BookGenre>(
                    isExpanded: true,
                    initialValue: _genre,
                    decoration: InputDecoration(
                      labelText: l.bookCategory,
                      prefixIcon: const Icon(Icons.local_offer_outlined),
                    ),
                    items: [
                      for (final genre in BookGenre.values)
                        DropdownMenuItem(
                          value: genre,
                          child: Text(
                            bookGenreLabel(l, genre.name),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _genre = value);
                    },
                  ),
                  if (_genre == BookGenre.other) ...[
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _customGenre,
                      maxLength: 80,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: l.genreOther,
                        prefixIcon: const Icon(Icons.edit_outlined),
                      ),
                      validator: (value) =>
                          (value ?? '').trim().isEmpty ? l.requiredField : null,
                    ),
                  ],
                  const SizedBox(height: 8),
                  DropdownButtonFormField<BookStatus>(
                    isExpanded: true,
                    initialValue: _status,
                    decoration: InputDecoration(labelText: l.bookStatus),
                    items: [
                      for (final status in BookStatus.values)
                        DropdownMenuItem(
                          value: status,
                          child: Text(
                            bookStatusLabel(l, status),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _status = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int?>(
                    isExpanded: true,
                    initialValue: _rating,
                    decoration: InputDecoration(labelText: l.bookRating),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(l.optional),
                      ),
                      for (var value = 1; value <= 5; value++)
                        DropdownMenuItem<int?>(
                          value: value,
                          child: Text('${'★' * value}  $value / 5'),
                        ),
                    ],
                    onChanged: (value) => setState(() => _rating = value),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _cover,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: l.bookCoverUrl,
                      prefixIcon: const Icon(Icons.image_outlined),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (value) {
                      final text = (value ?? '').trim();
                      if (text.isEmpty) return null;
                      final uri = Uri.tryParse(text);
                      return uri == null ||
                              !{'http', 'https'}.contains(uri.scheme) ||
                              uri.host.isEmpty
                          ? l.invalidPageRange
                          : null;
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _description,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      labelText: l.bookDescription,
                      alignLabelWithHint: true,
                    ),
                  ),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.calendar_month_outlined),
                      title: Text(l.bookStartDate),
                      subtitle: Text(
                        _startDate == null
                            ? l.optional
                            : MaterialLocalizations.of(
                                context,
                              ).formatMediumDate(_startDate!),
                      ),
                      onTap: _pickStartDate,
                      trailing: _startDate == null
                          ? null
                          : IconButton(
                              onPressed: () =>
                                  setState(() => _startDate = null),
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ],
              ),
            );
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                wide ? 40 : 20,
                20,
                wide ? 40 : 20,
                36,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 240,
                              child: Column(
                                children: [
                                  BookCover(book: bookPreview),
                                  const SizedBox(height: 16),
                                  Text(
                                    l.bookCoverUrl,
                                    textAlign: TextAlign.center,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 40),
                            Expanded(child: form),
                          ],
                        )
                      : Column(
                          children: [
                            SizedBox(
                              width: 150,
                              child: BookCover(book: bookPreview),
                            ),
                            const SizedBox(height: 24),
                            form,
                          ],
                        ),
                ),
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(l.save),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FormLoadError extends StatelessWidget {
  const _FormLoadError({required this.onRetry});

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
