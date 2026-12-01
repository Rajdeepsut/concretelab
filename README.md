hello dev myself rajdeep . pursuing civil engineering i build a open source repo for concrete mix proportion testing and analysis basics 

<div align="center">
  <img src="assets/branding/app_icon.png" width="92" alt="ConcreteLab app icon" />

  <h1>ConcreteLab</h1>

  **Offline concrete mix proportioning for Android, built on IS 10262:2019 and IS 456:2000.**

  [![Android CI](https://github.com/Rajdeepsut/concretelab/actions/workflows/android.yml/badge.svg)](https://github.com/Rajdeepsut/concretelab/actions/workflows/android.yml)
  [![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
  [![Android](https://img.shields.io/badge/Android-7.0%2B-3DDC84?logo=android&logoColor=white)](https://developer.android.com)
  [![SQLite](https://img.shields.io/badge/storage-SQLite-003B57?logo=sqlite&logoColor=white)](https://www.sqlite.org)
  [![License](https://img.shields.io/badge/license-not%20granted-B3261E)](#license)

  [![Download test APK](https://img.shields.io/badge/Download-test%20APK-1B5E20?logo=android&logoColor=white)](https://github.com/Rajdeepsut/concretelab/releases/tag/v1.0.0-test.1)
  &nbsp;·&nbsp;
  [Build from source](#build-from-source)
  &nbsp;·&nbsp;
  [Standards coverage](#standards-coverage)
</div>

---

ConcreteLab turns the standard mix-design procedure into a guided, reproducible workflow: enter the structural context, select materials, calculate the proportions, review every clause and check, save the revision to the device, and issue a professional PDF report.

Everything runs locally. There is no account, no network requirement, no analytics and no cloud database.

> [!IMPORTANT]
> The attached APK is a **release-mode test build signed with the Android debug keystore**. It is installable and suitable for evaluation, but it is not a Google Play build and must not be distributed as production software. Production signing and an on-device installation smoke test are still pending.

> [!CAUTION]
> ConcreteLab is a design aid, not a substitute for engineering judgement, site trials, or the current BIS-controlled standards. Trial mixes 1–4 must still be cast and tested, and the free w/c adjusted as required, before a proportion is adopted on site.

## At a glance

| | |
| --- | --- |
| **Platform** | Android 7.0+ (API 24), target SDK 36 |
| **Stack** | Flutter 3.50 · Dart 3.14 · SQLite · PDF |
| **Standards** | IS 10262:2019 · IS 456:2000 · IS 2386 (Part 3) |
| **Grades** | M10 through M60 |
| **Storage** | On-device SQLite; no cloud |
| **Reports** | Branded multi-page PDF, print and share |
| **Status** | `1.0.0` test build · source-available, unlicensed |

## Screenshots

| Home | Projects | Reference library |
| :---: | :---: | :---: |
| [<img src="docs/screenshots/home.png" width="230" alt="ConcreteLab home screen" />](docs/screenshots/home.png) | [<img src="docs/screenshots/projects.png" width="230" alt="Projects and revision history" />](docs/screenshots/projects.png) | [<img src="docs/screenshots/library.png" width="230" alt="Offline IS reference library" />](docs/screenshots/library.png) |

| Design wizard | Mix result |
| :---: | :---: |
| [<img src="docs/screenshots/wizard.png" width="260" alt="Five-step design wizard" />](docs/screenshots/wizard.png) | [<img src="docs/screenshots/result.png" width="260" alt="Mix design result screen" />](docs/screenshots/result.png) |

## What it does

- **Guided five-step design wizard** — project and exposure, workability, cement and admixture, aggregates, then review and save.
- **IS 10262:2019 proportioning** — target mean strength, Fig. 1 free w/c, Table 4 water content, slump and shape adjustments, Table 5 coarse-aggregate volume, absolute-volume proportioning, and Table 6 minimum-cement adjustment.
- **IS 456:2000 durability envelope** — maximum free w/c and minimum cement content by exposure class and member type, with a configurable maximum cement ceiling.
- **Automatic or manual w/c** — the Fig. 1 estimate is capped by the durability limit; a manual value is accepted but checked and reported.
- **Moisture and absorption correction** — converts SSD design masses to as-received wet masses and calculates the water to add at the mixer so the free w/c is preserved.
- **Transparent calculations** — every result carries its clause reference, formula, substitution, adopted value, and an explanatory step.
- **Pass / review / fail checks** — w/c, minimum cement, maximum cement, grade, and other design conditions in one place.
- **Batching sheet** — scale the mix from 0.01 m³ to 0.5 m³, with per-m³, per-batch and per-50-kg-cement quantities.
- **Projects and revisions** — keep projects, material presets, and an immutable revision history in SQLite; editing creates a new revision.
- **Professional PDF** — branded multi-page report with cover, inputs, proportions, calculations, checks, moisture correction, assumptions, and disclaimer; preview via the print sheet or share through Android.
- **Reference library** — the digitised IS tables and Fig. 1 curves are available offline inside the app.
- **Field-notebook UI** — warm paper, oxide green, safety orange, bundled Barlow and IBM Plex Mono fonts, light and dark themes.

## Standards coverage

| Area | Reference | Implementation |
| --- | --- | --- |
| Target mean strength | IS 10262:2019 Table 1 and Table 2 | Higher of `fck + 1.65σ` and `fck + X`, with the site-control note applied to σ |
| Free w/c | IS 10262:2019 Fig. 1 | Three digitised cement-strength curves, linear interpolation, durability cap |
| Water content | IS 10262:2019 Table 4 | 10 / 20 / 40 mm nominal aggregate, shape adjustment, slump adjustment, admixture water reduction |
| Air content | IS 10262:2019 Table 3 | Entrapped air by nominal aggregate size |
| Coarse aggregate volume | IS 10262:2019 Table 5 | Fine-aggregate zone and nominal size, w/c adjustment |
| Cement content | IS 10262:2019 Cl. 5.4 and IS 456 Table 5/6 | Calculated value raised to the adjusted durability minimum, capped by the maximum |
| Durability | IS 456:2000 Table 5 | Exposure class and reinforced/plain member type |
| Moisture correction | IS 10262:2019 Cl. 5.8; IS 2386 (Part 3) | Wet mass from moisture and absorption, free water deducted from added water |

Grades M10 through M60 are supported. The app intentionally does **not** model supplementary cementitious materials, self-compacting concrete, or mass-concrete thermal requirements.

## Design workflow

1. **Project and exposure** — grade, exposure, member type, site control, slump, placement and batch volume.
2. **Workability** — slump, placement method, pump reduction, and automatic or manual free w/c.
3. **Cement and admixture** — cement type and specific gravity, w/c mode, admixture type, dosage and water reduction.
4. **Aggregates** — fine and coarse aggregate type, zone, nominal size, shape, specific gravity, moisture and absorption.
5. **Review and save** — live proportions, checks, warnings, moisture correction, project and revision title.

A saved design recomputes its result from the stored input JSON, so history remains reproducible even if presentation code changes. “Edit & recalculate” writes a new revision rather than mutating the old one.

## Download

The current prerelease is **[v1.0.0-test.1](https://github.com/Rajdeepsut/concretelab/releases/tag/v1.0.0-test.1)**.

| Property | Value |
| --- | --- |
| File | `ConcreteLab-1.0.0-test.apk` |
| Package | `com.concretelab.app` |
| Version | 1.0.0 (versionCode 1) |
| Minimum Android | 7.0 / API 24 |
| Target SDK | 36 |
| Size | 60,660,079 bytes (57.85 MB) |
| SHA-256 | `4AEAEB49108377935914539893C287EAB01137A08EA3415454A0627BC64A0628` |
| Signing | Android debug keystore (test only) |

Install with ADB:

```bash
adb install -r ConcreteLab-1.0.0-test.apk
```

Or copy the APK to the phone and open it, allowing installation from the file manager when prompted. See [release verification](docs/RELEASE_VERIFICATION.md) for the build and artifact audit.

## Build from source

### Prerequisites

- Flutter 3.50.1 or newer on the stable channel
- Dart 3.14 or newer (installed with Flutter)
- JDK 17
- Android SDK with platform 36, build-tools 36.0.0 and NDK 28.2
- An Android device or emulator

The app has been built and verified with Flutter 3.50.1, JDK 17, Android SDK 36, build-tools 36.0.0 and NDK 28.2 on Windows.

### Run

```bash
flutter pub get
flutter run
```

### Analyze and test

```bash
flutter analyze
flutter test
```

The suite covers the IS table lookups, the M30 reference design, durability caps, moisture correction, the PDF document, the result screen and the dashboard shell. It currently contains 23 passing tests.

### Build an APK

```bash
flutter build apk --debug
```

The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

For a release build, add a private signing config to `android/app/build.gradle.kts` and replace the debug signing placeholder. The application ID is `com.concretelab.app`.

### Regenerate launcher and splash assets

```bash
python -m pip install pillow
python tool/generate_brand_assets.py
```

This rewrites the legacy launcher icons, adaptive-icon foregrounds, splash marks, and the source images in `assets/branding/`. The adaptive icon uses the ink background plus the three-plane cube foreground.

### Regenerate documentation screenshots

```bash
flutter test tool/screenshots/capture_screenshots_test.dart
```

The harness renders the real widget tree at 1080 × 2400 and writes the files in `docs/screenshots/`. It loads the bundled Barlow and IBM Plex Mono fonts plus Material Icons from the local Flutter SDK.

## Architecture

```text
lib/
  core/          theme, formatting, shared widgets, charts
  data/          SQLite database, repository, models, settings, demo data
  domain/        pure mix-design engine, validator, IS tables and enums
  services/      PDF report builder and print/share bridge
  ui/            shell, home, projects, library, settings, wizard, result
test/            engine, validator, PDF and widget tests
tool/            brand asset generator and screenshot harness
android/         Android host project and launcher/splash resources
```

The domain layer is pure Dart: the same `MixDesignInput` always produces the same `MixDesignResult`. The repository has a SQLite implementation for production and an in-memory implementation for tests and screenshots. The PDF builder consumes the saved record, so the report and the app always show the same numbers.

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for the calculation pipeline, schema, data flow and testing strategy.

## CI

[`.github/workflows/android.yml`](.github/workflows/android.yml) runs the analyzer and the full test suite on every push and pull request, then builds a debug APK on Ubuntu with Java 17 and uploads it as an artifact.

## Privacy

ConcreteLab stores projects, designs and material presets only in the app's local SQLite database, and preferences in local shared preferences. There is no analytics, network sync or account. PDF sharing is initiated by the user through the Android share sheet.

## Limitations and responsible use

- The implementation targets normal-weight, workability-controlled concrete proportioning for M10–M60.
- Aggregate properties, moisture, absorption and specific gravity must be measured; defaults are only starting points.
- The engine does not replace trial mixes, slump testing, strength acceptance, or project-specific specifications that may be stricter than IS 456.
- The digitised Fig. 1 curves and tables are reproduced for calculation transparency. Always verify against the current BIS-controlled copies before contractual use.
- ConcreteLab is not affiliated with or endorsed by the Bureau of Indian Standards.

## License

**No license has been selected. No permission is granted.**

This repository is public for viewing and evaluation only. You may not copy, modify, redistribute, sublicense, sell, or incorporate the source code or APK into another product without prior written permission from the copyright holder. GitHub's terms still allow viewing and forking within GitHub; those terms do not grant a license to reuse the work elsewhere.

The bundled **Barlow** and **IBM Plex Mono** fonts remain available under the SIL Open Font License 1.1; their license texts are included in [`assets/fonts/`](assets/fonts/). The app's own source code is not covered by those font licenses.

If you need a license for commercial or organisational use, open an issue or contact the maintainer through GitHub.

## Acknowledgements

Built with [Flutter](https://flutter.dev), [sqflite](https://pub.dev/packages/sqflite), [pdf](https://pub.dev/packages/pdf), [printing](https://pub.dev/packages/printing) and [share_plus](https://pub.dev/packages/share_plus). Typefaces: Barlow by Jeremy Tribby and IBM Plex Mono by IBM, both under the SIL Open Font License.

ConcreteLab is an independent project. IS 10262:2019 and IS 456:2000 are published by the Bureau of Indian Standards; this repository does not distribute those documents.

---

Maintained by [Rajdeep Sut](https://github.com/Rajdeepsut).
