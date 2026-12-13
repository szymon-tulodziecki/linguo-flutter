<p align="center">
  <img src="assets/logo/philosopher-mark.svg" width="132" alt="Linguo logo">
</p>

<h1 align="center">Linguo</h1>

<p align="center">
  Read EPUBs. Capture words in context. Remember them.
</p>

<p align="center">
  <a href="https://github.com/szymon-tulodziecki/linguo-flutter/actions/workflows/flutter-ci.yml">
    <img src="https://github.com/szymon-tulodziecki/linguo-flutter/actions/workflows/flutter-ci.yml/badge.svg" alt="Flutter CI">
  </a>
  <a href="https://sonarcloud.io/summary/new_code?id=szymon-tulodziecki_linguo-flutter">
    <img src="https://sonarcloud.io/api/project_badges/quality_gate?project=szymon-tulodziecki_linguo-flutter" alt="Quality gate">
  </a>
</p>

<p align="center">
  <img src="https://skillicons.dev/icons?i=flutter,dart,supabase,cloudflare,githubactions" height="44" alt="Flutter, Dart, Supabase, Cloudflare and GitHub Actions">
</p>

## What it does

<table>
  <tr>
    <td width="50%">
      <img src="assets/icons/icons8-read-pulsar-gradient/icons8-read-48.svg" width="32" alt="">
      <br><strong>Focused reading</strong><br>
      Import EPUB books and read in a layout designed for long sessions.
    </td>
    <td width="50%">
      <img src="assets/icons/icons8-translator-pulsar-gradient/icons8-translator-48.svg" width="32" alt="">
      <br><strong>Words in context</strong><br>
      Capture a word together with its sentence and translation.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="assets/icons/icons8-tarot-cards-pulsar-gradient/icons8-tarot-cards-48.svg" width="32" alt="">
      <br><strong>Built-in practice</strong><br>
      Review with typing, flashcards or a quick quiz.
    </td>
    <td width="50%">
      <img src="assets/icons/icons8-dashboard-pulsar-gradient/icons8-dashboard-48.svg" width="32" alt="">
      <br><strong>Tablet and e-ink ready</strong><br>
      Responsive colour and native black-and-white interfaces.
    </td>
  </tr>
</table>

## Code style

Keep Dart source files focused on one responsibility. Split them when a widget or another responsibility can stand on its own. Use the full 250-line limit only when the file has no natural split. Code carries no comments. The full rules are in [`CODING_STANDARDS.md`](CODING_STANDARDS.md).

## Run locally

```sh
cp .env.example .env
flutter pub get --enforce-lockfile
flutter run
```

Linguo needs your own Supabase project. Put its URL and publishable key
(Project Settings → API) in `.env`, then set the project up as described in
[Study data](#study-data). There are no user accounts to create: **Start reading**
on the welcome screen signs in an anonymous Supabase user.

To install the latest `main` on a USB-connected device as an update that keeps
its data, run `scripts/install-device.sh` (`--current` builds the checked-out
code instead, `--help` lists the options).

## Translation in context

The `translate-words` Edge Function sends captured words and their sentences
to Cloudflare Workers AI, within its free daily quota. Apply the migrations,
then copy the template and fill in the Cloudflare account ID and API token:

```sh
cp supabase/functions/.env.example supabase/functions/.env
supabase secrets set --env-file supabase/functions/.env
supabase functions deploy translate-words
```

The secrets can also be pasted under **Edge Functions → Secrets** in the
Supabase dashboard. Never add them to the root `.env`: it is bundled into the
app.

Without the function or its quota, words are translated alone by MyMemory.

## Checks

```sh
flutter analyze --no-pub
flutter test --no-pub
node --test test/functions/translate_words.test.ts
```

All tests live in `test/`:

| Tests | Command |
| --- | --- |
| `test/*_test.dart`: unit and widget tests | `flutter test --no-pub` |
| `test/functions/`: Edge Function, Node 24 or later | `node --test test/functions/translate_words.test.ts` |
| `test/device/`: on a USB-connected Android device | `scripts/device-test.sh` |

CI runs the analyzer, the Flutter and Edge Function tests with coverage, and a
[SonarQube Cloud](https://sonarcloud.io/summary/new_code?id=szymon-tulodziecki_linguo-flutter)
analysis for every pull request and every push to `main`. Pull requests that
change only documentation skip these steps. Merging needs that job, a
conventional PR title and conventional commit subjects to pass.

SonarQube settings live in `sonar-project.properties`. Start-up and Supabase
wiring are left out of coverage, and applied migrations are left out of
duplication checks, because they must not change.

### Study data

Apply every file in `supabase/migrations/` in order before releasing the
client, and enable **Anonymous sign-ins** under
Authentication in the Supabase dashboard.

- `study_accounts` holds one row per user: sets and preferences, including
  translation languages. Every settings update must advance the revision the
  client read, so a stale device cannot overwrite newer settings.
- `study_words` holds one row per captured word, so edits to different words
  never conflict.
- `load_study` reads an account in one snapshot; `save_study_edit` saves an
  edit's words and settings in one transaction and is the only way to write
  words.
- `reading_progress` holds the chapter, position and last opening of each
  book per user, keyed by the book's EPUB identifier.
- All tables are protected by RLS and scoped to `auth.uid()`.

Each installation signs in an anonymous Supabase user, and its data is stored
like any other account's. Signing out ends that user for good, so its words,
sets and progress cannot be opened again. Only imported EPUB files and their
covers stay on the device.

On first opening an empty account, an installation from before account sync
offers to import its device files or discard them. They may belong to whoever
used the device before, so nothing moves without that choice. See
[`docs/data-contract.md`](docs/data-contract.md) for the stored shapes.
