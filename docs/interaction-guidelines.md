# Interaction decisions

Keep these product decisions when changing the UI (user feedback, September 2026).

- Reader pages turn through horizontal swipes or explicit footer arrows only.
  Single taps must never turn a page or toggle fullscreen: that conflicts with
  selecting words. Fullscreen has its own explicit toggle.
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
  complete illustration at its original aspect ratio, with text below on
  phones and beside it on wider screens. Do not crop the artwork or obscure
  the book/figure with a text gradient. Freshly imported books start at 0%, without
  a filled progress bar.
- Reject identical source/target language pairs before capture and practice.
  Do not silently accept an unchanged machine-translation response. Valid
  cognates can be confirmed manually; machine translation is not infallible.

Keep screens modular: shared controls, artwork, persistence and study queues
belong in their own focused files.
