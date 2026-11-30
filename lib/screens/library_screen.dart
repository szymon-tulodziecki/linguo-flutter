import 'package:flutter/material.dart';

import '../data/library_book.dart';
import '../services/library_service.dart';
import '../theme/app_theme.dart';
import '../widgets/catalog_search.dart';
import '../theme/compact_theme.dart';
import '../theme/eink_theme.dart';
import '../theme/surface_layout.dart';
import '../widgets/editorial_masthead.dart';
import '../widgets/library/shelf_book_card.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/library/library_book_card.dart';
export '../widgets/library/book_cover.dart';
import 'reader_screen.dart';

part 'library_screen_view.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.loadBooks, this.embedded = false});
  final bool embedded;

  final Future<List<LibraryBook>> Function()? loadBooks;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<LibraryBook>? _books;
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _reload();
    LibraryService.revision.addListener(_reload);
  }

  @override
  void dispose() {
    LibraryService.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final books = await (widget.loadBooks ?? LibraryService.load)();
    if (mounted) setState(() => _books = books);
  }

  Future<void> _import() async {
    setState(() => _importing = true);
    final result = await LibraryService.importEpub();
    if (!mounted) return;
    setState(() => _importing = false);

    if (result.cancelled) return;

    if (result.error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error!)));
      return;
    }

    await _reload();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('Added "${result.book!.title}".')));
  }

  Future<void> _confirmRemove(LibraryBook book) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this book?'),
        content: Text(
          '"${book.title}" leaves the shelf with its reading progress. '
          'Saved words stay.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (yes != true) return;
    await LibraryService.remove(book);
    await _reload();
  }

  @override
  Widget build(BuildContext context) => _LibraryBrowser(
    embedded: widget.embedded,
    books: _books,
    importing: _importing,
    onImport: _import,
    onRefresh: _reload,
    onOpen: _openBook,
    onRemove: _confirmRemove,
  );

  Future<void> _openBook(LibraryBook book) async {
    if (widget.loadBooks == null) await LibraryService.markOpened(book);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderScreen(book: book)),
    );
    await _reload();
  }
}
