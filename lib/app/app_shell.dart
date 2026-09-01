import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../widgets/playful.dart';
import '../data/library_book.dart';
import '../screens/dashboard_tab.dart';
import '../screens/dictionary_tab.dart';
import '../screens/flashcards_tab.dart';
import '../screens/library_screen.dart';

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
      body: Blobs(
        child: IndexedStack(
          index: _index,
          children: [
            DashboardTab(onGoToTab: _goTo, loadBooks: widget.loadBooks),
            LibraryScreen(loadBooks: widget.loadBooks),
            FlashcardsTab(loadWords: widget.loadWords),
            DictionaryTab(loadWords: widget.loadWords),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _goTo,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Pulpit',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            label: 'Czytaj',
          ),
          NavigationDestination(
            icon: Icon(Icons.style_outlined),
            label: 'Fiszki',
          ),
          NavigationDestination(
            icon: Icon(Icons.translate_outlined),
            label: 'Słownik',
          ),
        ],
      ),
    );
  }
}
