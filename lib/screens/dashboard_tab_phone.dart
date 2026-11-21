part of 'dashboard_tab.dart';

class _PhoneDashboard extends StatelessWidget {
  const _PhoneDashboard({
    required this.header,
    required this.books,
    required this.recent,
    required this.activity,
    required this.onRefresh,
    required this.onGoToTab,
    required this.onOpen,
  });

  final Widget header;
  final List<LibraryBook>? books;
  final List<LibraryBook> recent;
  final List<ActivityDay> activity;
  final Future<void> Function() onRefresh;
  final ValueChanged<int>? onGoToTab;
  final ValueChanged<LibraryBook> onOpen;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: onRefresh,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
      children: [
        header,
        const SizedBox(height: 32),
        const Eyebrow('YOUR DAILY CHAPTER'),
        const SizedBox(height: 10),
        Text(
          'A little reading.\nA wider world.',
          style: TextStyle(
            fontFamily: bookFont,
            fontSize: roomy(context, 34.0, 46.0),
            height: 1.22,
            letterSpacing: -1,
            color: ink,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Discover a story. Make its words your own.',
          style: TextStyle(
            color: slate,
            fontSize: roomy(context, 15.0, 18.0),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: roomy(context, 200.0, 260.0),
            width: double.infinity,
            child: Image.asset(
              'assets/illustrations/home-reading-nook.png',
              fit: BoxFit.cover,
              semanticLabel: 'A quiet reading chair beside an open book',
            ),
          ),
        ),
        const SizedBox(height: 24),
        if (books == null)
          const LinearProgressIndicator()
        else if (recent.isEmpty)
          StartCard(onAdd: () => onGoToTab?.call(1))
        else
          ContinueCard(book: recent.first, onOpen: () => onOpen(recent.first)),
        const SizedBox(height: 32),
        Row(
          children: [
            Expanded(
              child: Text(
                'Make it stick',
                style: TextStyle(
                  fontFamily: bookFont,
                  fontSize: roomy(context, 23.0, 30.0),
                  color: ink,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Your learning',
              onPressed: () => onGoToTab?.call(2),
              icon: const Icon(Icons.arrow_forward_rounded),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Small sessions. Words that stay with you.',
          style: TextStyle(color: slate, height: 1.5),
        ),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              PracticeCard(
                icon: Icons.style_outlined,
                title: 'Flashcards',
                subtitle: 'Turn recognition into recall.',
                label: 'Review words',
                onTap: () => onGoToTab?.call(2),
              ),
              PracticeCard(
                icon: Icons.keyboard_alt_outlined,
                title: 'Type it out',
                subtitle: 'Find the word from memory.',
                label: 'Practise writing',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TypingReviewScreen()),
                ),
              ),
            ];
            if (constraints.maxWidth < 360) {
              return Column(
                children: [cards[0], const SizedBox(height: 12), cards[1]],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: 14),
                Expanded(child: cards[1]),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Glass(
          onTap: () => onGoToTab?.call(3),
          child: const Row(
            children: [
              Icon(Icons.collections_bookmark_outlined, color: teal, size: 22),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your word collections',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'A little of every book, saved.',
                      style: TextStyle(color: slate, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, size: 18, color: slate),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ActivityCalendar(days: activity),
      ],
    ),
  );
}
