# Contributing

ConcreteLab is currently a **source-available, unlicensed** project. The source
is public for review and evaluation, but no reuse license has been granted yet.
For that reason, code contributions and pull requests are **not being accepted**
until the licensing position is settled.

## Issues are welcome

Bug reports and well-scoped feature suggestions are useful. Please use the
issue templates and include:

- the app version and build number;
- the Android version and device model;
- exact reproduction steps;
- expected and actual behaviour;
- screenshots or logcat output where relevant.

Please remove project names, client details and other personal data from
screenshots before uploading them.

## Security reports

Do not open a public issue for a security problem. Follow
[SECURITY.md](SECURITY.md) and use GitHub's private advisory flow.

## Development checks

If you are reviewing or testing the project locally:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

The app requires Flutter 3.50.1 or newer, Dart 3.14, JDK 17 and Android SDK 36.

## Licensing

By opening a pull request or submitting code by any other means, you confirm
that you have the right to submit it and that it may be distributed under the
project's eventual license. Because no license exists yet, maintainers may
decline unsolicited code contributions.
