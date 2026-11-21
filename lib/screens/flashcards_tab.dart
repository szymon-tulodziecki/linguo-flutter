import 'dart:async';

import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/word_collection.dart';
import '../data/library_book.dart';
import '../services/library_service.dart';
import '../services/word_service.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../theme/surface_layout.dart';
import '../widgets/sets/collection_welcome.dart';
import '../widgets/adaptive_paged_body.dart';
import '../widgets/language_picker.dart';
import '../widgets/learning/learning_intro.dart';
import '../widgets/sets/collection_tile.dart';
import 'dictionary_tab.dart';
import 'library_screen.dart';
import 'study_launcher.dart';

part 'flashcards_tab_view.dart';

class FlashcardsTab extends StatefulWidget {
  const FlashcardsTab({
    super.key,
    this.loadWords,
    this.loadBooks,
    this.onOpenLibrary,
  });
  final Future<List<CapturedWord>> Function()? loadWords;
  final Future<List<LibraryBook>> Function()? loadBooks;
  final VoidCallback? onOpenLibrary;
  @override
  State<FlashcardsTab> createState() => _FlashcardsTabState();
}

class _FlashcardsTabState extends State<FlashcardsTab> {
  List<CapturedWord>? _words;
  List<LibraryBook> _books = const [];
  StudyMode _mode = StudyMode.typing;
  SetSort _sort = SetSort.due;
  @override
  void initState() {
    super.initState();
    _reload();
    WordService.revision.addListener(_reload);
  }

  @override
  void dispose() {
    WordService.revision.removeListener(_reload);
    super.dispose();
  }

  Future<void> _reload() async {
    final words = await (widget.loadWords ?? WordService.load)();
    if (mounted) setState(() => _words = words);
    unawaited(_reloadCovers());
  }

  Future<void> _reloadCovers() async {
    final books = await (widget.loadBooks ?? LibraryService.load)();
    if (mounted) setState(() => _books = books);
  }

  @override
  Widget build(BuildContext context) => _FlashcardsView(
    words: _words,
    books: _books,
    mode: _mode,
    sort: _sort,
    loadWords: widget.loadWords,
    loadBooks: widget.loadBooks,
    onOpenLibrary: widget.onOpenLibrary,
    onModeChanged: (mode) => setState(() => _mode = mode),
    onSortChanged: (sort) => setState(() => _sort = sort),
  );
}
