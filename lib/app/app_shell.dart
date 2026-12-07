import 'package:flutter/material.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../screens/dashboard_tab.dart';
import '../screens/flashcards_tab.dart';
import '../screens/sets_screen.dart';
import '../screens/library_screen.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/home/dashboard_header.dart';
import '../screens/profile_settings_screen.dart';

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
    this.onSignOut,
    this.onKeepAccount,
    this.guest = false,
  });

  final int initialIndex;

  final Future<List<LibraryBook>> Function()? loadBooks;

  final Future<List<CapturedWord>> Function()? loadWords;

  final Future<void> Function()? onSignOut;

  final Future<void> Function()? onKeepAccount;

  final bool guest;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index = widget.initialIndex;

  Future<void> _logout() async {
    final keepAccount = widget.onKeepAccount;
    final choice = await showDialog<_SignOutChoice>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: Text(
          widget.guest
              ? 'Your guest words and sets are lost when you sign out. '
                    'Sign in with Microsoft to keep them.'
              : 'Books stay on this device. Words and sets stay in your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _SignOutChoice.cancel),
            child: const Text('Cancel'),
          ),
          if (widget.guest && keepAccount != null)
            TextButton(
              onPressed: () => Navigator.pop(context, _SignOutChoice.keep),
              child: const Text('Keep with Microsoft'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context, _SignOutChoice.signOut),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    try {
      switch (choice) {
        case _SignOutChoice.signOut:
          await widget.onSignOut?.call();
        case _SignOutChoice.keep:
          await keepAccount?.call();
        case _SignOutChoice.cancel || null:
          return;
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not change the account. Try again.')),
      );
    }
  }

  void _goTo(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final content = IndexedStack(
      index: _index,
      children: [
        DashboardTab(
          onGoToTab: _goTo,
          loadBooks: widget.loadBooks,
          loadWords: widget.loadWords,
        ),
        LibraryScreen(loadBooks: widget.loadBooks, embedded: true),
        FlashcardsTab(
          loadWords: widget.loadWords,
          loadBooks: widget.loadBooks,
          onOpenLibrary: () => _goTo(1),
        ),
        SetsScreen(loadWords: widget.loadWords, loadBooks: widget.loadBooks),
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
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  extended: true,
                  minExtendedWidth: 200,
                  selectedIndex: _index,
                  onDestinationSelected: _goTo,
                  indicatorColor: isEink(context)
                      ? const Color(0xFFDDDDDD)
                      : coral.withValues(alpha: 0.10),
                  leading: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        BrandMark(size: 64),
                        SizedBox(height: 8),
                        Text(
                          'linguo',
                          style: TextStyle(
                            fontFamily: bookFont,
                            fontSize: 28,
                            color: ink,
                          ),
                        ),
                      ],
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
                    child: SafeArea(
                      bottom: false,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                            child: DashboardHeader(
                              onSettings: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ProfileSettingsScreen(),
                                ),
                              ),
                              onLogout: _logout,
                            ),
                          ),
                          Expanded(child: content),
                        ],
                      ),
                    ),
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
                    animationDuration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : null,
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

enum _SignOutChoice { cancel, keep, signOut }
