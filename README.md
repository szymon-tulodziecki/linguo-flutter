# linguo

Linguo — ebook reader z przechwytywaniem słów, tłumaczeniem w kontekście i nauką przez fiszki (spaced repetition)

## Automated checks

[Flutter CI](.github/workflows/flutter-ci.yml) runs `flutter analyze` and the full
test suite on every push and pull request. It can also be started manually from
the Actions tab once the workflow is on the default branch.

CI uses Flutter **3.47.2** (Dart 3.13.2), installs dependencies from
`pubspec.lock`, and creates `.env` from the blank `.env.example`. No Supabase
keys or repository secrets are needed; tests do not connect to Supabase.
Keep the Flutter version in the workflow in sync with SDK upgrades.

To run the same checks locally, ensure a local `.env` exists (copy
`.env.example` only if you do not already have one), then run:

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
```

The status check is named **Analyze and test**. Making it mandatory before a
merge is a separate repository ruleset/branch-protection setting; the workflow
does not change repository protection rules.

## Microsoft sign-in

Linguo uses Microsoft Entra ID through Supabase Auth. Copy `.env.example` to
`.env` and add the project's Supabase publishable key. The Azure provider must
be enabled in Supabase and its redirect allow list must contain:

```text
com.linguo.linguo://login-callback/
```

The Azure application itself redirects to Supabase:

```text
https://zznzohagdugedmwekpcy.supabase.co/auth/v1/callback
```

Azure's client secret belongs in the Supabase provider configuration. Never add
it to this repository or to the Flutter `.env` file.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
