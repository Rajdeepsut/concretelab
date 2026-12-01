# ConcreteLab

<img src="assets/branding/app_icon.png" width="96" align="right" alt="ConcreteLab app icon" />

**Offline concrete mix proportioning for Android, built on IS 10262:2019 and IS 456:2000.**

ConcreteLab turns the standard mix-design procedure into a guided, reproducible workflow: enter the structural context, select materials, calculate the proportions, review every clause and check, save the revision to the device, and issue a professional PDF report. Everything runs locally — no account, no network, no cloud database.

> **Engineering disclaimer:** ConcreteLab is a design aid, not a substitute for engineering judgement, site trials, or the current BIS-controlled standards. Trial mixes 1–4 must still be cast and tested, and the free w/c adjusted as required, before a proportion is adopted on site.

---

## What it does

- **Guided five-step design wizard** — grade and exposure, cement and water, fine aggregate, coarse aggregate, moisture and review.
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

1. **Context** — grade, exposure, member type, site control, slump, placement, batch volume.
2. **Cement and water** — cement type and specific gravity, w/c mode, admixture type, dosage and water reduction.
3. **Fine aggregate** — type, zone, specific gravity, moisture and absorption.
4. **Coarse aggregate** — nominal size, shape, specific gravity, moisture and absorption.
5. **Review** — live proportions, checks, warnings, moisture correction, project and revision title; save.

A saved design recomputes its result from the stored input JSON, so history remains reproducible even if presentation code changes. “Edit & recalculate” writes a new revision rather than mutating the old one.

## Tech stack

- **Flutter 3.50 / Dart 3.14** with the `material_ui` package
- **Provider** and `ChangeNotifier` for app state
- **SQLite** via `sqflite` for projects, designs and material presets
- **shared_preferences** for theme, default batch volume and report identity
- **pdf** and **printing** for report generation, preview and sharing
- **Barlow** and **IBM Plex Mono**, bundled under the SIL Open Font License

The domain layer is pure Dart: the same `MixDesignInput` always produces the same `MixDesignResult`. The repository has a SQLite implementation for production and an in-memory implementation for tests.

## Project layout

```
lib/
  core/          theme, formatting, shared widgets, charts
  data/          SQLite database, repository, models, settings, demo data
  domain/        pure mix-design engine, validator, IS tables and enums
  services/      PDF report builder and print/share bridge
  ui/            shell, home, projects, library, settings, wizard, result
test/            engine, validator, PDF and widget tests
tool/            brand asset generator (Python + Pillow)
android/         Android host project and launcher/splash resources
```

## Getting started

### Prerequisites

- Flutter 3.50.1 or newer on the stable channel
- Dart 3.14 or newer (installed with Flutter)
- JDK 17
- Android SDK with a recent platform and build tools
- An Android device or emulator

The app has been built and verified with Flutter 3.50.1, JDK 17, Android SDK 36, build-tools 36.0.0 and NDK 28.2 on Windows. This delivery includes `dist/ConcreteLab-1.0.0-test.apk`, built in release mode and signed with the debug keystore; configure a real release keystore before publishing.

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

The suite covers the IS table lookups, the M30 reference design, durability caps, moisture correction, the PDF document, the result screen and the dashboard shell.

### Build an APK

```bash
flutter build apk --debug
```

The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

For a release build, add a signing config to `android/app/build.gradle.kts` and replace the debug signing placeholder. The application ID is `com.concretelab.app`.

### Regenerate launcher and splash assets

```bash
python -m pip install pillow
python tool/generate_brand_assets.py
```

This rewrites the legacy launcher icons, adaptive-icon foregrounds, splash marks, and the source images in `assets/branding/`. The adaptive icon uses the ink background plus the three-plane cube foreground.

## CI

`.github/workflows/android.yml` runs the analyzer and the full test suite on every push and pull request, then builds a debug APK on Ubuntu with Java 17 and uploads it as an artifact.

## Privacy

ConcreteLab stores projects, designs and material presets only in the app's local SQLite database, and preferences in local shared preferences. There is no analytics, network sync or account. PDF sharing is initiated by the user through the Android share sheet.

## Limitations and responsible use

- The implementation targets normal-weight, workability-controlled concrete proportioning for M10–M60.
- Aggregate properties, moisture, absorption and specific gravity must be measured; defaults are only starting points.
- The engine does not replace trial mixes, slump testing, strength acceptance, or project-specific specifications that may be stricter than IS 456.
- The digitised Fig. 1 curves and tables are reproduced for calculation transparency. Always verify against the current BIS-controlled copies before contractual use.
- ConcreteLab is not affiliated with or endorsed by the Bureau of Indian Standards.

## License

No license has been selected yet. The source is shared for review only; do not redistribute or reuse it until a license is added before public release.
