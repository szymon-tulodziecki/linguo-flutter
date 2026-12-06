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
</p>

<p align="center">
  <img src="https://skillicons.dev/icons?i=flutter,dart,supabase,azure,githubactions" height="44" alt="Flutter, Dart, Supabase, Azure and GitHub Actions">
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

Keep Dart source files focused on one responsibility. Split them when a widget or another responsibility can stand on its own. Use the full 250-line limit only when the file has no natural split.

## Run locally

```sh
cp .env.example .env
flutter pub get --enforce-lockfile
flutter run
```

Add the Supabase publishable key to `.env` to enable Microsoft sign-in. The
reader can also be opened in guest mode.

## Microsoft sign-in

Authentication uses Microsoft Entra ID through Supabase Auth.

| Configuration | Value |
| --- | --- |
| Mobile redirect URL | `com.linguo.linguo://login-callback/` |
| Azure redirect URL | `https://zznzohagdugedmwekpcy.supabase.co/auth/v1/callback` |

Keep the Azure client secret in Supabase. Never add it to `.env` or the
repository.

## Checks

```sh
flutter analyze --no-pub
flutter test --no-pub
```

CI runs both commands for every push and pull request.

### Study data

Apply `supabase/migrations/202612060001_study_accounts.sql` before releasing
the client. Signed-in users have a per-user row protected by RLS. The revision
prevents a stale device from overwriting newer edits. Guests can enter directly
and keep study data in memory until the app closes or the account changes.
On first opening an empty account, an existing installation offers to move
its local vocabulary and set preferences into that account. The import
removes the old files only after the account write succeeds.
