# Interaction decisions

Keep these product decisions when changing the UI.

- Use the Home account menu and the reader’s three-dot menu as the reference
  for every dropdown that offers actions. Build it with [AppPopupMenu and
  AppMenuAction](../lib/widgets/app_popup_menu.dart) so the trigger, heading,
  row dividers, disabled actions and e-ink styling stay consistent across screens.
  Opening a menu anchors it to its trigger. Tapping outside or pressing Back
  dismisses the panel and keeps the user on the current screen.
- Home, Library, Learning and Sets share the app shell header. Keep the same
  title, language picker, account menu and safe-area spacing when switching
  tabs. Align the first content block in every tab to the same top and side insets.
- Reader pages turn through horizontal swipes or explicit footer arrows only.
  Single taps must never turn a page or toggle fullscreen: that conflicts with
  selecting words. Fullscreen has its own explicit toggle.
- Capture requires three completed taps on the same word occurrence while
  capture mode is ON (at most 450 ms between taps). Single/double taps are inert.
  Changing words, cancelling a tap with a swipe, or changing mode/page resets
  the sequence. Triple-tapping a newly saved highlight undoes that capture;
  Reader options also offers Undo last saved word. Undo removes only words
  newly added during this reader session, not previously saved vocabulary.
- Measure and render book text with the same explicit typography, independent
  of inherited UI letter spacing. Verify page slices against available height,
  preserve all source offsets, and leave clearance above the footer.
- Capture and fullscreen share the same toggle component: matching hover/focus
  styling, a clearly filled ON state, and an unfilled OFF state. No extra
  selection-status banner or footer message.
- Successful word captures use an occurrence highlight, not repeated snackbars.
  Already-saved words are quiet. Real persistence/configuration errors remain
  visible; missing translations are handled in the collection/editor.
- Source words are normalised to lowercase, without surrounding punctuation.
  Keep accents, combining marks, apostrophes and compound-word hyphens. A capture
  contains one lexical word, not a sentence or punctuation-only token.
- Study is word-to-word, without sentence clues. Unknown/incorrect words return
  later until independently recalled. Wrong answers are visibly red and have a
  readable correction. Continue requires acknowledgment; optionally require
  copying the correction first. Copying a shown answer is not a successful
  recall and must not produce another FSRS grade.
- A book/language pair is a collection containing sets. Changing set size
  regroups automatic sets; a duplicated set is a snapshot of word references,
  not duplicated dictionary records or independent review history.
- Card artwork selection belongs in Profile & preferences, not on the cards.
- Use actual icons, never emoji. Learning illustrations are mode-specific:
  keyboard, flashcards, quiz. No photographic backgrounds with green overlays.
- Library illustrations use the warm gouache/paper-collage style of Home, with
  their natural colours preserved. Library and collection banners show the
  complete illustration at its original aspect ratio. Compact/e-ink headers
  place a short title beside a small, uncropped illustration; full editorial
  banners put text below on phones and beside it on wider screens. Do not crop the artwork or obscure
  the book/figure with a text gradient. Freshly imported books start at 0%, without
  a filled progress bar.
- Reject identical source/target language pairs before capture and practice.
  Do not silently accept an unchanged machine-translation response. Valid
  cognates can be confirmed manually; machine translation is not infallible.
- E-ink reader mode is an opt-in, device-local setting in Profile & preferences.
  Use a white surface, black text/controls, explicit borders and dedicated
  black-ink app illustrations. Use grayscale for imported EPUB covers and
  artwork without a dedicated e-ink variant.
  Preserve original colour assets and the user's card design when toggling.
  Reduce motion (route transitions, card flips and button-driven page turns),
  while keeping swipe navigation and word selection available. Incorrect
  answers must remain recognisable by text/icons, not colour alone.
  This is an app display preference, not a hardware refresh/ghosting control.
- On e-ink, Home is a single page. Library, Learning, Sets, collection batches
  and vocabulary lists use explicit previous/next buttons and whole-row pages,
  not continuous scrolling. Search/sort changes reset the relevant page.
  Reserve room for page controls and honour system text size. Keep a scrolling
  accessibility fallback when a keyboard, landscape viewport or very large
  type makes a complete row impossible; never hide controls to force a fit.
  Keep library books above the fold, with a brief masthead and no marketing
  paragraph. Artwork uses contain, not cover, including the colour Home hero.
  The e-ink in-app emblem is black ink with a thin outline frame and transparent
  negative space; it must not carry an opaque ivory/white background plate.
- Compact interface is an independent, saved preference. Reduce navigation,
  heading and decorative artwork space without changing book typography,
  system density or accessibility text scaling. Keep usable touch targets.

Keep screens modular: shared controls, artwork, persistence and study queues
belong in their own focused files.
