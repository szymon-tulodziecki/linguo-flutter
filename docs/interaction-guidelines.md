# Interaction guidelines

Preserve these product decisions when changing the UI. Architecture and data
ownership are defined in [`CODING_STANDARDS.md`](../CODING_STANDARDS.md).

## App shell and menus

- Home, Library, Learning and Sets share a header. Keep the title, account
  menu and safe-area spacing consistent; align their content.
- Use the Home account menu and Reader overflow menu as the pattern for action
  menus. Use [AppPopupMenu and AppMenuAction](../lib/widgets/app_popup_menu.dart);
  anchor menus to their trigger and dismiss on outside tap or Back.

## Reader

- Turn pages by horizontal swipe or explicit footer arrows only. A tap selects
  text; it never turns a page or toggles fullscreen.
- Capture a word with three taps on the same occurrence within 450 ms while
  capture mode is on. Single and double taps do nothing; changing the word,
  page or mode resets the sequence. Triple-tap a word captured in this session
  to undo it; Reader options also offers **Undo last saved word**.
- Capture works offline. A word that cannot be saved is kept on the device,
  highlighted like any capture and saved when the app is back online; reading
  progress is kept the same way. Learning shows how many words wait for a
  connection. Only a failure to keep the word on the device is an error.
- Keep word selection, capture and fullscreen controls distinct. Show successful
  captures as occurrence highlights, not repeated snackbars; keep real errors
  visible.
- A successfully imported book shows up in the library without a snackbar;
  keep import errors, such as a duplicate book, visible.
- Measure and render book text with the same typography. Preserve source
  offsets and ensure page content fits above the footer.

## Responsive and accessible UI

- Adapt layouts to available space. Do not crop or obscure illustrations;
  preserve their aspect ratio. Put editorial banner text below artwork on
  phones and beside it on wider screens.
- E-ink mode uses white surfaces, black controls, explicit borders and reduced
  motion. Use grayscale for artwork without an e-ink variant; preserve colour
  assets and card design when toggling. Wrong answers must not rely on colour
  alone, and the calendar marks reading, practice and planned practice with
  icons of different shapes.
- The calendar turns its month by a horizontal swipe or its arrow buttons. The
  month slides, except in e-ink mode and with reduced motion.
- E-ink mode and screens under 600 dp high use a lower app bar and 48 dp
  buttons. Typing keeps the prompt, answer and button above the keyboard.
  After a miss on a short screen the correction takes priority over the prompt.
- In e-ink mode, remove a word from a set with its button, not a swipe, which
  can collide with Android's back gesture.
- Home may scroll in e-ink mode to show the whole month. Use previous/next paging for other long lists
  where practical, with a scrolling fallback for constrained viewports or
  larger text. Keep library books visible without a marketing paragraph.
- Compact mode reduces navigation and decoration, not book text size, system
  text scaling or touch-target usability.

## Shared interaction details

- Use real icons, never emoji. Learning illustrations are specific to typing,
  flashcards or quiz. Card artwork is selected in Profile & preferences.
- For word normalization, study feedback, collections and card behavior, see
  [`learning.md`](learning.md).
