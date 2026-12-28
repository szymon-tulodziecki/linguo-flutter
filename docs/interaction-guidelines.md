# Interaction guidelines

Preserve these product decisions when changing the UI. Architecture and data
ownership are defined in [`CODING_STANDARDS.md`](../CODING_STANDARDS.md).

## App shell and menus

- Home, Library, Learning and Sets share a header. Keep the title, account
  menu and safe-area spacing consistent; align their content.
- Use the Home account menu and Reader overflow menu as the pattern for action
  menus. Use [AppPopupMenu and AppMenuAction](../lib/widgets/app_popup_menu.dart);
  anchor menus to their trigger and dismiss on outside tap or Back. A book's
  options button in Library opens such a menu; removing the book is an item in
  it, never the button's direct action.

## Reader

- Turn pages by horizontal swipe or explicit footer arrows only. A tap selects
  text; it never turns a page or toggles fullscreen.
  Fullscreen hides the footer, except in e-ink mode, where its arrows stay.
- Capture a word with three taps on the same occurrence within 450 ms while
  capture mode is on. Single and double taps do nothing; changing the word,
  page or mode resets the sequence. Triple-tap a word captured in this session
  to undo it; Reader options also offers **Undo last saved word**.
- The translation of a captured word takes its place in the text, highlighted, in
  the form that fits the sentence when it is known. Until it arrives, the
  original stays highlighted. Only the captured occurrence is replaced. A
  copy of the word in another language never replaces the learner's own.
  **Show original words** in the reader controls brings all originals back, and
  **Show translations** covers them again. Page breaks never move: when longer
  translations do not fit, the text of that page gets smaller, down to 70%.
- Capture works offline. A word that cannot be saved is kept on the device,
  highlighted like any capture and saved when the app is back online; reading
  progress is kept the same way. Learning shows how many words wait for a
  connection. Only a failure to keep the word on the device is an error.
- Keep word selection, capture and fullscreen controls distinct. Show successful
  captures as occurrence highlights, not repeated snackbars; keep real errors
  visible.
- A successfully imported book shows up in the library without a snackbar;
  keep import errors, such as a duplicate book, visible.
- Measure and render book text with the same typography, except on a page made
  smaller for its translations. Preserve source
  offsets and ensure page content fits above the footer.

## Responsive and accessible UI

- Adapt layouts to available space. Never stretch an illustration. The Home and
  Library pictures may be cropped to fill their part of the card, as long as
  the chair or the reader stays visible; do not crop others or cover any with
  text. Put banner text below artwork on phones and beside it on wider screens.
- Every screen shares one set of colours, corner radii and text styles from
  [app_theme.dart](../lib/theme/app_theme.dart). Titles use Literata, everything
  else Nunito, in sentence case. The smallest text is 13 dp, or 14 in e-ink.
  Each card has at most one filled button.
- Cards are flat: a plain fill and a thin border, with no texture, gradient or
  shadow. Only flashcards and menus cast one. Lists of books, sets and learning
  modes are rows of one card, separated by a line. Sand marks the scheduled
  session, which e-ink marks with a 2 dp border.
- E-ink mode uses white surfaces, black controls, explicit borders and reduced
  motion. Use grayscale for artwork without an e-ink variant; preserve colour
  assets and card design when toggling. Wrong answers must not rely on colour
  alone, and the calendar marks reading, practice and planned practice with
  icons of different shapes.
- The calendar turns its month by a horizontal swipe or its arrow buttons. The
  month slides, except in e-ink mode and with reduced motion. Only today and
  days with an activity have a background; e-ink outlines them and shows today
  white on black. Thin lines separate the weeks. A day cannot be opened: the
  calendar only shows it, and the **Scheduled** card in Sets gives the next
  session's words and starts it.
- Home shows the current book, the scheduled session and the month. Learning
  opens with the same session, then the modes and recent sets. The session card
  gives its words and **Practise**, or **Practise early** before its day, and is
  hidden when nothing is scheduled.
- Phones and tablets whose shortest side is at least 720 dp zoom the whole
  interface so it lays out as on a 616 dp screen, at most 1.4 times, so text,
  icons and covers stay readable at arm's length. This includes e-ink
  mode; the web is not zoomed. In colour mode a tablet from 600 dp lays out as
  on a 667 dp screen, so its cards sit side by side and the month fits Home.
  Large tablets also show larger covers in Sets.
- Sets opens with the **Scheduled** card: the book, its knowledge, the next session,
  **Change book** and **Practise**, or **Practise early** before its day. Every set
  row offers Typing, Flashcards and Quiz as icon buttons, or one menu on narrow
  screens. The menu beside the search field sorts the books and opens **Words**
  and **Trash**.
- E-ink mode and screens under 600 dp high use a lower app bar and 48 dp
  buttons. Typing keeps the prompt, answer and button above the keyboard.
  After a miss on a short screen the correction takes priority over the prompt.
- In e-ink mode, remove a word from a set with its button, not a swipe, which
  can collide with Android's back gesture.
- In e-ink with compact mode Home fits one screen without scrolling at the
  default text size, even on an Onyx Go 6 running Linguo at 350 dpi (490 × 662
  dp): a one-row book card, the scheduled session, the month, which grows into
  the space left, and a row of quick actions. The calendar's key carries the
  month's day counts. Learning fits too, with the two most recent sets. To fit, calendar days are 28 dp rows that grow with
  larger text. The first-word card in Learning and Sets takes at most a quarter
  of the screen. Larger text may scroll. Without compact mode, e-ink Home keeps the reading-room card and the practice section and may scroll. Use
  previous/next paging for other long lists where practical, with a scrolling
  fallback for constrained viewports or larger text. Keep library books visible
  without a marketing paragraph.
- Compact mode reduces navigation and decoration, not book text size, system
  text scaling or touch-target usability.

## Shared interaction details

- Use real icons, never emoji. Learning illustrations are specific to typing,
  flashcards or quiz. Card artwork is selected in Profile & preferences.
- For word normalization, study feedback, collections and card behavior, see
  [`learning.md`](learning.md).
