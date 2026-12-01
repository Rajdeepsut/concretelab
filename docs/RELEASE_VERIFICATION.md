# Release verification — v1.0.0-test.1

This document records the audit for the first public test build. It is a
snapshot; always compare the downloaded file against the checksum below.

## Artifact

| Property | Value |
| --- | --- |
| Release | `v1.0.0-test.1` (prerelease) |
| File | `ConcreteLab-1.0.0-test.apk` |
| Size | 60,660,079 bytes (57.85 MB) |
| SHA-256 | `4AEAEB49108377935914539893C287EAB01137A08EA3415454A0627BC64A0628` |
| Package | `com.concretelab.app` |
| Application label | `ConcreteLab` |
| Version name | `1.0.0` |
| Version code | `1` |
| Minimum SDK | `24` (Android 7.0) |
| Target SDK | `36` |
| Compile SDK | `36` |
| Signing | Android debug certificate, APK Signature Scheme v2 |
| Build mode | Release (`flutter build apk --release`) |

The APK is **not** committed to Git. It is attached to the GitHub prerelease
so that the repository stays source-only and the binary remains an explicit
download.

## Toolchain

| Tool | Version |
| --- | --- |
| Flutter | 3.50.1 (stable) |
| Dart | 3.14.0 |
| JDK | 17.0.21.1+2 |
| Android SDK | 36 |
| Build tools | 36.0.0 |
| NDK | 28.2 |
| Host | Windows |

## Verification commands

```bash
flutter analyze
flutter test
flutter build apk --release

aapt dump badging build/app/outputs/flutter-apk/app-release.apk
apksigner verify --print-certs --verbose build/app/outputs/flutter-apk/app-release.apk
sha256sum ConcreteLab-1.0.0-test.apk
```

## Results

- `flutter analyze`: no issues.
- `flutter test`: 23 tests passing.
- `aapt`: package, label, version, minimum SDK and target SDK match the values
  above.
- `apksigner`: APK verifies with the Android Debug certificate.
- Signer certificate SHA-256:
  `095B827532C3F800935428C9F2127EE9171BC1239E9F6D24E9AAEFC8BD140C95`.

## Known gaps

- The signing key is the standard Android debug key. Anyone holding the debug
  key could produce an update that Android treats as the same signer. This
  build is for evaluation only.
- No physical Android device or emulator was available during preparation, so
  installation, launch, PDF print and share were not smoke-tested on hardware.
- Google Play / App Bundle delivery has not been configured.

## Reproducing the build

From a clean checkout:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

A local release build will not be byte-for-byte identical because build
timestamps and signing metadata vary. Verify the package identity and signer
instead of expecting an identical checksum.
