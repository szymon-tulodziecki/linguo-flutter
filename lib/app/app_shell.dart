import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/captured_word.dart';
import '../data/library_book.dart';
import '../screens/dashboard_tab.dart';
import '../screens/flashcards_tab.dart';
import '../screens/sets_screen.dart';
import '../screens/library_screen.dart';
import '../theme/app_theme.dart';
import '../theme/eink_theme.dart';
import '../widgets/brand_mark.dart';
import '../widgets/study_reminder_listener.dart';
import '../widgets/home/dashboard_header.dart';
import '../screens/profile_settings_screen.dart';

const _destinations = [
  ('home', 'Home'),
  ('library', 'Library'),
  ('learning', 'Learning'),
  ('sets', 'Sets'),
];

class _NavIcon extends StatelessWidget {
  const _NavIcon(this.name, {this.selected = false});

  final String name;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final size = IconTheme.of(context).size ?? 24;
    final eink = isEink(context);
    final variant = eink ? '_eink' : '';
    return SvgPicture.asset(
      'assets/icons/nav/$name$variant.svg',
      width: size,
      height: size,
      colorFilter: eink && selected
          ? const ColorFilter.mode(Colors.white, BlendMode.srcIn)
          : null,
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.initialIndex = 0,
    this.loadBooks,
    this.loadWords,
    this.isGuest = true,
    this.onSignOut,
  });

  final int initialIndex;

  final Future<List<LibraryBook>> Function()? loadBooks;

  final Future<List<CapturedWord>> Function()? loadWords;

  final bool isGuest;

  final Future<void> Function()? onSignOut;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index = widget.initialIndex;

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: Text(
          widget.isGuest
              ? 'Books stay on this device, but your words, sets and reading '
                    'progress belong to this session and cannot be brought '
                    'back.'
              : 'Books stay on this device. Your words, sets and reading '
                    'progress stay in your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.onSignOut?.call();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not sign out. Try again.')),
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
        SetsScreen(
          loadWords: widget.loadWords,
          loadBooks: widget.loadBooks,
          onOpenLibrary: () => _goTo(1),
        ),
      ],
    );
    return StudyReminderListener(
      onOpen: () => _goTo(2),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return Scaffold(
            body: Row(
              children: [
                if (wide) ...[_rail(context), const VerticalDivider(width: 1)],
                Expanded(child: _page(context, content)),
              ],
            ),
            bottomNavigationBar: wide ? null : _bottomBar(context),
          );
        },
      ),
    );
  }

  TextStyle? _railLabel(BuildContext context, Set<WidgetState> states) =>
      Theme.of(context).navigationBarTheme.labelTextStyle
          ?.resolve(states)
          ?.copyWith(fontSize: 14);

  Widget _rail(BuildContext context) => NavigationRail(
    selectedLabelTextStyle: _railLabel(context, {WidgetState.selected}),
    unselectedLabelTextStyle: _railLabel(context, {}),
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    extended: true,
    scrollable: true,
    minExtendedWidth: 200,
    selectedIndex: _index,
    onDestinationSelected: _goTo,
    indicatorColor: Theme.of(context).navigationBarTheme.indicatorColor,
    leading: const Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          BrandMark(size: 64),
          SizedBox(height: 8),
          Text(
            'linguo',
            style: TextStyle(fontFamily: bookFont, fontSize: 28, color: ink),
          ),
        ],
      ),
    ),
    destinations: [
      for (final (icon, label) in _destinations)
        NavigationRailDestination(
          icon: _NavIcon(icon),
          selectedIcon: _NavIcon(icon, selected: true),
          label: Text(label),
        ),
    ],
  );

  Widget _page(BuildContext context, Widget content) => Center(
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
                  MaterialPageRoute<void>(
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
  );

  Widget _bottomBar(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: paperInk(context, rule))),
    ),
    child: NavigationBar(
      animationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : null,
      selectedIndex: _index,
      onDestinationSelected: _goTo,
      destinations: [
        for (final (icon, label) in _destinations)
          NavigationDestination(
            icon: _NavIcon(icon),
            selectedIcon: _NavIcon(icon, selected: true),
            label: label,
          ),
      ],
    ),
  );
}
