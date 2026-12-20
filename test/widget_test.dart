import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:linguo/app/app_shell.dart';
import 'package:linguo/data/captured_word.dart';
import 'package:linguo/data/library_book.dart';
import 'package:linguo/screens/welcome_screen.dart';
import 'package:linguo/screens/review_session_screen.dart';
import 'package:linguo/theme/app_theme.dart';

import 'support/fake_auth.dart';

Future<List<LibraryBook>> emptyShelf() async => [];

Future<List<CapturedWord>> noWords() async => [];

CapturedWord word(String text) => CapturedWord(
  word: text,
  sentence: 'He fished alone in a $text in the Gulf Stream.',
  translation: 'łódka',
  addedAt: DateTime.now(),
  due: DateTime.now(),
);

Widget app(Widget home) => MaterialApp(theme: buildAppTheme(), home: home);

Widget shell({int tab = 0, Future<List<CapturedWord>> Function()? words}) =>
    app(
      AppShell(
        initialIndex: tab,
        loadBooks: emptyShelf,
        loadWords: words ?? noWords,
      ),
    );

void main() {
  testWidgets('the welcome screen starts without an account', (tester) async {
    final auth = FakeAuth();
    addTearDown(auth.close);
    await tester.pumpWidget(app(WelcomeScreen(auth: auth)));

    expect(find.textContaining('Microsoft'), findsNothing);
    expect(
      find.textContaining('The limits of my', findRichText: true),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.arrow_forward_rounded), findsNothing);
    await tester.ensureVisible(find.text('Start reading'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start reading'));
    expect(auth.guestCalls, 1);
  });

  testWidgets('bottom navigation reaches every section', (tester) async {
    await tester.pumpWidget(shell());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Library').last);
    await tester.pumpAndSettle();
    expect(find.text('Add EPUB'), findsWidgets);

    await tester.tap(find.text('Learning').last);
    await tester.pumpAndSettle();
    expect(find.text('Typing'), findsOneWidget);

    await tester.tap(find.text('Sets').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Your first collection starts with a book.'),
      findsOneWidget,
    );
  });

  testWidgets('an empty shelf asks for a book instead of showing nothing', (
    tester,
  ) async {
    await tester.pumpWidget(shell(tab: 1));
    await tester.pumpAndSettle();

    expect(find.text('Add EPUB'), findsWidgets);
  });

  testWidgets('an empty sets tab says where sets come from', (tester) async {
    await tester.pumpWidget(shell(tab: 3));
    await tester.pumpAndSettle();

    expect(
      find.text('Your first collection starts with a book.'),
      findsOneWidget,
    );
    expect(find.text('Open library'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('flashcards ask for a self-check only after flipping', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(ReviewSessionScreen(loadWords: () async => [word('skiff')])),
    );
    await tester.pumpAndSettle();

    expect(find.text('Knew it').hitTestable(), findsNothing);

    expect(find.text('skiff'), findsOneWidget);
    expect(find.text('łódka'), findsNothing);
    await tester.tap(find.text('Flip card'));
    await tester.pumpAndSettle();

    expect(find.text('łódka'), findsOneWidget);
    expect(find.text('skiff'), findsNothing);
    expect(find.text('Knew it'), findsOneWidget);
    expect(find.text("Didn't know"), findsOneWidget);
    await tester.tap(find.text('Flip card'));
    await tester.pumpAndSettle();
    expect(find.text('skiff'), findsOneWidget);
  });

  testWidgets('a session with nothing due does not crash', (tester) async {
    await tester.pumpWidget(app(const ReviewSessionScreen(loadWords: noWords)));
    await tester.pumpAndSettle();

    expect(find.text('No cards yet'), findsOneWidget);
  });
}
