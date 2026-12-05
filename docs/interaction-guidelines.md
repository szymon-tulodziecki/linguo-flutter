# Interaction guidelines

Preserve these product decisions when changing the UI. Architecture and data
ownership are defined in [`CODING_STANDARDS.md`](../CODING_STANDARDS.md).

## Reader

- Turn pages by horizontal swipe or explicit footer arrows only. A tap selects
  text; it never turns a page or toggles fullscreen.
- Capture a word with three taps on the same occurrence within 450 ms while
  capture mode is on. Single and double taps do nothing; changing the word,
  page or mode resets the sequence. Triple-tap a word captured during this
  reading session to undo it; Reader options also offers **Undo last saved word**.
- Keep word selection, capture and fullscreen controls distinct and clear.
  Show successful captures as occurrence highlights, not repeated snackbars;
  keep real errors visible.
- Measure and render book text with the same typography. Preserve source
  offsets and ensure page content fits above the footer.

## Responsive and accessible UI

- Adapt layouts to available space. Do not crop or obscure illustrations;
  preserve their aspect ratio. On phones, place editorial banner text below
  artwork; on wider screens, it may sit beside it.
- E-ink mode is an opt-in display preference: use white surfaces, black
  controls, explicit borders and reduced motion. Preserve colour assets and
  card design when toggling; use grayscale for artwork without an e-ink variant.
  Keep wrong answers distinguishable without relying on colour alone.
- In e-ink mode, Home is one page; other long lists use explicit previous/next
  paging where practical. Keep a scrolling fallback when the viewport, keyboard
  or text scaling makes paging unusable. Never hide controls to force a fit.
- Compact mode reduces navigation and decoration, not book text size, system
  text scaling or touch-target usability.

## Shared interaction details

- Use real icons, never emoji. Learning illustrations are specific to typing,
  flashcards or quiz. Card artwork is selected in Profile & preferences.
- Reject identical source and target languages before capture or practice.
  An unchanged automatic translation requires manual review.
- For word normalization, study feedback, collections and card behavior, see
  [`learning.md`](learning.md).
