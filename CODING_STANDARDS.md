# Coding standards

These are project-specific architecture and product constraints. Formatting
and statically detectable rules belong in `analysis_options.yaml` and the
existing Flutter tooling, not in this document.

## Screens and components

- `lib/screens/` contains top-level app screens and distinct, independently
  navigable flows. A screen does not have to be part of the primary navigation:
  typing, flashcards and quiz are separate learning screens.
- Screens compose the UI and coordinate the flow. Extract substantial,
  self-contained UI into focused widgets under `lib/widgets/`; do not turn
  screens into large collections of unrelated UI and domain logic.
- Share components and behavior when they are reused. Keep each abstraction
  focused; do not extract trivial one-off elements without a clear benefit.
- Do not write code comments or doc comments. Name things and split methods
  so the code explains itself; keep the reasoning in commits and PRs.

## Responsibilities

- Keep UI composition in screens and widgets, data types in `lib/data/`,
  external I/O and integrations in `lib/services/`, and small shared helpers
  in `lib/utils/`.
- Services handle boundaries such as Supabase, files, platform APIs and
  network requests. Keep business rules, study flow and presentation logic
  outside services, in small, testable domain code.
- The signed-in user's data is a `Study` (account, words, translation queue)
  that `StudySession` creates and provides through `StudyScope`. Screens and
  widgets read it from the scope; services receive the account or `Study`
  they work on. Do not add global mutable state for user data.
- Reuse shared rules instead of implementing the same behavior in multiple
  screens, widgets or services. Report integration and persistence failures
  explicitly; do not disguise them as empty data or successful operations.

## Responsive UI

- Support phones, tablets, e-ink devices and web layouts. Base layout decisions
  on available constraints, using tools such as `LayoutBuilder`, `MediaQuery`
  and existing theme tokens.
- Treat fixed screen widths, heights and positions as a warning sign. Use
  fixed dimensions only where the element has an intentional fixed scale, and
  verify the result with small viewports, landscape, the on-screen keyboard,
  localized text and increased text scaling.
- Prefer adaptive layout or scrolling over clipped content or hidden controls.
  Preserve usable touch targets and accessibility at larger text sizes.
- Preserve the product behavior in
  [`docs/interaction-guidelines.md`](docs/interaction-guidelines.md), including
  e-ink and compact-interface requirements.

## Data and persistence

- On mobile, ebook files are the only user data stored persistently on-device.
  Vocabulary, collections, sets, edits, reading and study progress, settings
  and preferences belong in Supabase.
- Supabase is the shared source of truth for mobile and the planned web app.
  The only offline write queue is the device outbox for captured words and
  reading progress (see [`docs/data-contract.md`](docs/data-contract.md#device-outbox)).
  Do not add another persistent local copy or queue without an explicit
  product decision.
- In-memory state may support the active view, but it is not durable storage.
  Reload user data from Supabase after restart and surface connectivity and
  persistence errors.
- Keep imported ebooks available locally for offline reading. Store related
  user data, such as reading progress and captured words, in Supabase.
- Access Supabase through a focused integration layer. Scope records to the
  authenticated user and enforce access with Supabase policies; client-side
  filtering alone is not authorization.
- Design data contracts and schema changes for use by both mobile and web
  clients.

## Tests and verification

- Add focused tests for new or changed domain behavior. For UI changes, cover
  the relevant screen sizes and display modes.
- Run the relevant Flutter tests and analyzer checks for code changes. See
  [`README.md`](README.md#checks) for the repository commands.

## Product behavior references

Detailed behavior has one home in the product documents:

- Reader interactions, capture, responsive layouts and display modes:
  [`docs/interaction-guidelines.md`](docs/interaction-guidelines.md).
- Learning modes, queues, review scheduling and sets:
  [`docs/learning.md`](docs/learning.md).
