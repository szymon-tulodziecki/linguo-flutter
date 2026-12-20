# AGENTS.md — Linguo

Linguo is a Flutter app for reading ebooks, capturing vocabulary and practising
it. This file routes coding agents to the project guidance; detailed product
behavior and architecture rules live in their respective documents.

## Doing this → read that

| Doing | Read |
|---|---|
| Setting up, running or testing | [`README.md`](README.md) |
| Writing or reviewing code | [`CODING_STANDARDS.md`](CODING_STANDARDS.md) |
| Changing reader interactions, responsive UI, e-ink or compact mode | [`docs/interaction-guidelines.md`](docs/interaction-guidelines.md) |
| Changing learning modes, study queues, review scheduling or sets | [`docs/learning.md`](docs/learning.md) |
| Understanding how reading, sets, the calendar and both algorithms fit together | [`docs/decisions/learning-path.md`](docs/decisions/learning-path.md) |
| Changing analyzer or formatting rules | [`analysis_options.yaml`](analysis_options.yaml) and the existing Flutter tooling |

## Working rules

- Read the relevant guidance and inspect the existing implementation before
  changing it. Follow the established patterns and keep changes focused.
- Treat coding standards as the target architecture. Some existing code may
  not yet comply; do not assume documented target behavior is already
  implemented or refactor unrelated code. When changing a persistence flow,
  follow the Supabase policy in `CODING_STANDARDS.md` and call out any required
  migration or incompatibility.
- Keep product decisions in their product documents. Do not copy their
  implementation details into this file.
- Run the relevant checks from `README.md` for code changes and report the
  exact commands and outcomes.
