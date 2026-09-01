import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../screens/dashboard_tab.dart';
import '../screens/dictionary_tab.dart';
import '../screens/flashcards_tab.dart';
import '../screens/library_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/playful.dart';

const _destinations = [
  ('dashboard', 'Pulpit', coral),
  ('read', 'Czytaj', teal),
  ('tarot-cards', 'Fiszki', sun),
  ('translator', 'Słownik', grape),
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
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          indicatorColor: _destinations[_index].$3.withValues(alpha: 0.22),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _goTo,
          destinations: [
            for (final (name, label, _) in _destinations)
              NavigationDestination(
                icon: Opacity(opacity: 0.4, child: _NavIcon(name)),
                selectedIcon: _NavIcon(name),
                label: label,
              ),
          ],
        ),
      ),
    );
  }
}

class _NavIcon extends StatelessWidget {
  const _NavIcon(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/icons8-$name-pulsar-gradient/icons8-$name-96.svg',
      width: 28,
      height: 28,
    );
  }
}
