import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../screens/dashboard_tab.dart';
import '../screens/flashcards_tab.dart';
import '../screens/sets_screen.dart';
import '../screens/library_screen.dart';
import '../theme/app_theme.dart';

const _destinations = [
  (Icons.space_dashboard_outlined, 'Home'),
  (Icons.auto_stories_outlined, 'Library'),
  (Icons.style_outlined, 'Learning'),
  (Icons.collections_bookmark_outlined, 'Sets'),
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
    final content = IndexedStack(
      index: _index,
      children: [
        DashboardTab(onGoToTab: _goTo, loadBooks: widget.loadBooks),
        LibraryScreen(loadBooks: widget.loadBooks),
        FlashcardsTab(
          loadWords: widget.loadWords,
          onOpenLibrary: () => _goTo(1),
        ),
        SetsScreen(loadWords: widget.loadWords),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Scaffold(
          body: Row(
            children: [
              if (wide) ...[
                NavigationRail(
                  backgroundColor: cream,
                  extended: true,
                  minExtendedWidth: 200,
                  selectedIndex: _index,
                  onDestinationSelected: _goTo,
                  indicatorColor: coral.withValues(alpha: 0.10),
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Text(
                      'linguo',
                      style: TextStyle(
                        fontFamily: bookFont,
                        fontSize: 28,
                        color: ink,
                      ),
                    ),
                  ),
                  destinations: [
                    for (final (icon, label) in _destinations)
                      NavigationRailDestination(
                        icon: Icon(icon),
                        label: Text(label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
              ],
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: content,
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: rule)),
                  ),
                  child: NavigationBar(
                    selectedIndex: _index,
                    onDestinationSelected: _goTo,
                    destinations: [
                      for (final (icon, label) in _destinations)
                        NavigationDestination(icon: Icon(icon), label: label),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
