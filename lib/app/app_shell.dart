import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../screens/dashboard_tab.dart';
import '../screens/flashcards_tab.dart';
import '../screens/sets_screen.dart';
import '../screens/library_screen.dart';

const _destinations = [
  (Icons.grid_view_rounded, 'Home'),
  (Icons.menu_book_rounded, 'Library'),
  (Icons.school_rounded, 'Learning'),
  (Icons.folder_rounded, 'Sets'),
];

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.initialIndex = 0,
    this.loadBooks,
    this.loadWords,
  });

  final int initialIndex;

  final Future<List<LibraryBook>> Function()? loadBooks;

  final Future<List<CapturedWord>> Function()? loadWords;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index = widget.initialIndex;

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          DashboardTab(onGoToTab: _goTo, loadBooks: widget.loadBooks),
          LibraryScreen(loadBooks: widget.loadBooks),
          FlashcardsTab(loadWords: widget.loadWords),
          SetsScreen(loadWords: widget.loadWords),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: [
          for (final (icon, label) in _destinations)
            NavigationDestination(icon: Icon(icon), label: label),
        ],
      ),
    );
  }
}
