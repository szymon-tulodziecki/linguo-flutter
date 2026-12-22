<p align="center">
  <img src="assets/logo/philosopher-mark.svg" width="132" alt="Linguo logo">
</p>

<h1 align="center">Linguo</h1>

<p align="center">
  Read EPUBs. Capture words in context. Remember them.
</p>

<p align="center">
  <a href="https://github.com/szymon-tulodziecki/linguo-flutter/actions/workflows/flutter-ci.yml"><img src="https://github.com/szymon-tulodziecki/linguo-flutter/actions/workflows/flutter-ci.yml/badge.svg" alt="Flutter CI"></a>
  <a href="https://sonarcloud.io/summary/new_code?id=szymon-tulodziecki_linguo-flutter"><img src="https://sonarcloud.io/api/project_badges/quality_gate?project=szymon-tulodziecki_linguo-flutter" alt="Quality gate"></a>
  <a href="https://sonarcloud.io/summary/new_code?id=szymon-tulodziecki_linguo-flutter"><img src="https://sonarcloud.io/api/project_badges/measure?project=szymon-tulodziecki_linguo-flutter&metric=coverage" alt="Coverage"></a>
</p>

<p align="center">
  <img src="https://skillicons.dev/icons?i=flutter,dart,supabase,cloudflare,githubactions" height="44" alt="Flutter, Dart, Supabase, Cloudflare and GitHub Actions">
</p>

<p align="center">
  <a href="#getting-started">Getting started</a> ·
  <a href="#supabase">Supabase</a> ·
  <a href="#development">Development</a> ·
  <a href="#documentation">Documentation</a>
</p>

<p align="center">
  <img src="docs/images/demo.gif" width="420" alt="Linguo on a small tablet: opening a book from Home, turning pages, saving two words and reviewing flashcards">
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

## Getting started

You need Flutter 3.50 (stable) and your own [Supabase](https://supabase.com)
project, set up as described in [Supabase](#supabase).

```sh
cp .env.example .env
flutter pub get --enforce-lockfile
flutter run
```

Put the project's URL and publishable key (Project Settings → API) in `.env`.
**Start reading** on the welcome screen signs in an anonymous Supabase user, so
no account is needed. To add one, see
[Accounts and device data](#accounts-and-device-data).

To install the latest `main` on a USB-connected device as an update that keeps
its data, run `scripts/install-device.sh`. `--current` builds the checked-out
code instead, and `--help` lists the options.

## Supabase

### Database

1. Apply every file in `supabase/migrations/` in order before releasing the
   client.
2. Enable **Anonymous sign-ins** under Authentication in the dashboard.

| Table or function | Holds |
| --- | --- |
| `languages` | The supported languages; every language column refers to it. |
| `users` | The email addresses that may have an account, and the account of each. |
| `profiles` | One row per user with their settings, including the native language. Every settings update must advance the revision the client read, so a stale device cannot overwrite newer settings. |
| `books` | Each user's books, keyed by the book's EPUB identifier, with the language chosen for them. |
| `collections` | A book and language pair that captured words belong to. |
| `words` | One row per captured word and its review state, so edits to different words never conflict. |
| `study_sets`, `study_set_words` | Edited sets and the words in them, in order. |
| `reviews` | Every review of a word, recorded by the database. |
| `reading_progress` | The chapter, position and last opening of each book. |
| `reading_days` | The days on which each book was read. |
| `load_study` | Reads an account in one snapshot. |
| `load_activity` | Reads the practice and reading days of the calendar. |
| `save_study_edit` | Saves an edit's words and settings in one transaction; the only way to write them. |
| `save_reading_progress` | Saves a book's reading progress. |
| `rename_book` | Moves a book saved by an old app version to its EPUB key. |

All tables are protected by RLS and scoped to `auth.uid()`; clients may only
read them and write through the functions. `users` is closed to clients. The
stored shapes are in [`docs/data-contract.md`](docs/data-contract.md).

### Accounts and device data

**Start reading** signs in an anonymous Supabase user, and its data is stored
like any other account's. Signing out ends that user for good, so its words,
sets and progress cannot be opened again. Only imported EPUB files and their
covers stay on the device.

**I have an account** signs in with an email and password, and its data is
there again after signing out or on another device. The app has no sign-up, and
the database refuses an account for any address that is not in `users`, so the
public key in the app cannot be used to register. Leave sign-ups enabled in the
dashboard: turning them off also turns off anonymous sign-ins.

Add an account with the project's secret key (Project Settings → API Keys),
which the script asks for together with the password. No email is sent.

```sh
python3 scripts/add-account.py reader@example.com
```

`--user ID` gives an existing user the address and password instead, keeping
their data. Use it to turn a guest into an account or to set a new password; it
signs the user out on every device. Never commit the secret key or real
addresses.

### Translation in context

The `translate-words` Edge Function sends captured words and their sentences
to Cloudflare Workers AI, within its free daily quota. Without the function or
its quota, words are translated alone by MyMemory.

Copy the template, fill in the Cloudflare account ID and API token, then
deploy:

```sh
cp supabase/functions/.env.example supabase/functions/.env
supabase secrets set --env-file supabase/functions/.env
supabase functions deploy translate-words
```

The secrets can also be pasted under **Edge Functions → Secrets** in the
dashboard. Never add them to the root `.env`: it is bundled into the app.

## Development

### Code style

- Keep each Dart file focused on one responsibility, and split it when a
  widget or another responsibility can stand on its own.
- Use the full 250-line limit only when a file has no natural split.
- Code carries no comments.

The full rules are in [`CODING_STANDARDS.md`](CODING_STANDARDS.md).

### Tests

| Tests | Command |
| --- | --- |
| Database access policies (Docker, isolated PostgreSQL) | `scripts/test-rls.sh` |
| Performance report parser | `python3 test/functions/performance_report_test.py` |
| Analyzer | `flutter analyze --no-pub` |
| `test/*_test.dart`: unit and widget tests | `flutter test --no-pub` |
| `test/functions/`: Edge Function, Node 24 or later | `node --test test/functions/translate_words.test.ts` |
| `integration_test/`: on a USB-connected Android device | `scripts/device-test.sh` |
| `integration_test/app_test.dart`: layout and reader flow on a Firebase Test Lab phone and tablet | `scripts/build-release.sh`, then the **Test Lab devices** workflow |

[`simulations/simulation.ipynb`](simulations/simulation.ipynb) compares Leitner,
SM-2 and FSRS-6 on 1000 words with the app's session plan. It is also
available [in Polish](simulations/simulation.pl.ipynb).

### Continuous integration

Every pull request and every push to `main` runs the analyzer, the Flutter and
Edge Function tests with coverage, and a
[SonarQube Cloud](https://sonarcloud.io/summary/new_code?id=szymon-tulodziecki_linguo-flutter)
analysis. Pull requests that change only documentation skip these steps.

A pull request can be merged when that job passes and its title and commit
subjects follow [Conventional Commits](https://www.conventionalcommits.org).
`main` takes rebase merges only.

The **Release** workflow builds from `main` every night when there are new
commits, and on demand from `main`. It publishes a `nightly` pre-release with
`Linguo-VERSION.apk` to install and two test APKs for Firebase Test Lab. A `v*`
tag matching the `pubspec.yaml` version publishes a release with the app APK
only, and must be signed with the release key. It needs the `SUPABASE_URL` and
`SUPABASE_PUBLISHABLE_KEY` secrets. With `ANDROID_KEYSTORE_BASE64`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD` the
APK is signed with that key, so it updates an installed Linguo. In CI, Gradle
downloads Maven Central artifacts from Google's mirror, set in
`.github/gradle/central-mirror.gradle`.

The **Test Lab devices** workflow runs after each new nightly release, daily
at 12:00 UTC on the latest nightly even without new code, and on demand. The
daily run skips a nightly published in the last 20 hours unless the failure
issue below is open, so a nightly is normally tested once a day. That uses 2 of
Test Lab's 5 free physical-device runs and leaves room for runs on demand. It
takes the test APKs from the nightly release and runs the layout
suite and the reader flow on a real Pixel 8 and Pixel Tablet in
[Firebase Test Lab](https://firebase.google.com/docs/test-lab/flutter/integration-testing-with-flutter):
three generated EPUBs are added, one is read, its text enlarged, two words
caught and quizzed. The run's summary page links to the Test Lab report with
logs and videos. It needs the `FIREBASE_SERVICE_ACCOUNT` secret,
a service account key of the `FIREBASE_PROJECT` variable's project, and is
skipped without them. When a run fails, its summary, with each failed test,
its message and the Flutter exceptions from the device log, goes into a "Test
Lab devices are failing" issue, which the next passing run closes. When Test
Lab refuses to run the tests, for example because the day's runs are used up,
the issue gives its reason instead. The GitHub
app in Google Chat follows the repository's issues, so failures reach the chat.
Each device counts as one of the five no-cost runs a day.
The layout and reader suites use generated data and never reach Supabase.
The performance suite also measures pagination and capture while translation is
pending. Each run keeps raw samples in JSON and CSV, device logs and a Markdown
summary in a 90-day GitHub Actions artifact. It posts the summary to a separate
**Test Lab performance results** issue when it measured anything; failure
reporting keeps its own issue.
The APK commit and build mode are included: the current test APK is a debug
build, so these numbers must not be described as release-build performance.

For real save, account-refresh and translation round-trip measurements, set
`BENCHMARK_SUPABASE_URL` and `BENCHMARK_SUPABASE_PUBLISHABLE_KEY` in GitHub
Actions secrets to a dedicated test project with the migrations, anonymous
sign-in and `translate-words` deployed. Only its public client key is bundled;
never use a service-role key. Without these values, network metrics are
explicitly marked skipped. Each device run creates an anonymous test account and deletes that account
in its cleanup step, cascading to its study data and reading progress. Apply
`20261218095614_delete_anonymous_account.sql` before running configured network
benchmarks. Its RPC can delete only the authenticated caller, and only if that
account is anonymous. A cleanup failure fails the test and is recorded in the
performance report; a killed process or lost connection can still leave an
account requiring cleanup. Network failures produce error records and fail that test. Five
samples are recorded per metric; pagination has one unreported warm-up.
`capture_memory` checks the capture path independently of translation latency;
`save_word` measures the real database write, and `sync` an account refresh. Test Lab has no e-ink
devices, so e-ink is still checked on a Boox.

SonarQube settings live in `sonar-project.properties`. Start-up and Supabase
wiring are left out of coverage, and applied migrations are left out of
duplication checks, because they must not change.

## Documentation

| Document | Covers |
| --- | --- |
| [`CODING_STANDARDS.md`](CODING_STANDARDS.md) | Architecture, persistence and test rules |
| [`docs/interaction-guidelines.md`](docs/interaction-guidelines.md) | Reader interactions, responsive UI, e-ink and compact mode |
| [`docs/learning.md`](docs/learning.md) | Learning modes, study queues, review scheduling and sets |
| [`docs/data-contract.md`](docs/data-contract.md) | Stored tables and the save call |
| [`docs/decisions/learning-path.md`](docs/decisions/learning-path.md) | How reading, sets, the calendar, FSRS and SM-2 work together, and why |

## License

Linguo is proprietary: all rights reserved, see [`LICENSE`](LICENSE). The
repository is public so the code can be read, but it may not be copied,
modified, distributed or run as a service without written permission.

The review scheduling algorithm in `lib/services/review_scheduler.dart` is
available under the MIT License, see [`LICENSE-MIT`](LICENSE-MIT). The `fsrs`
package it builds on, the fonts and the Icons8 icons keep their own licences.
