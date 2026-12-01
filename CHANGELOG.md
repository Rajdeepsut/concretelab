# Changelog

All notable changes to ConcreteLab are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
This project does not yet use semantic-versioned releases beyond its test build;
version numbers describe the app's `versionName`.

## [1.0.0] — 2026-12-01

### Added

- Guided five-step mix-design workflow for M10–M60 concrete.
- IS 10262:2019 target strength, Fig. 1 free w/c, Table 3 air content,
  Table 4 water content, Table 5 coarse-aggregate volume and Table 6
  minimum-cement adjustment.
- IS 456:2000 durability limits by exposure class and reinforced/plain member
  type, with an optional maximum cement ceiling.
- Automatic w/c selection capped by durability, plus checked manual entry.
- Absolute-volume proportioning with moisture and absorption correction for
  as-received aggregates and added mixer water.
- Transparent calculation steps with clause references, formulas and
  substitutions.
- Pass, review and fail checks for w/c, cement content and grade requirements.
- Batch scaling and a per-50-kg-cement batching sheet.
- SQLite projects, immutable design revisions and reusable material presets.
- Branded multi-page PDF reports with preview, print and Android share.
- Offline IS reference library for the digitised tables and Fig. 1 curves.
- Light and dark field-notebook theme with bundled Barlow and IBM Plex Mono
  fonts.
- Adaptive launcher icon, branded splash screen and a reproducible Python
  brand-asset generator.
- GitHub Actions workflow for analysis, tests and a debug APK artifact.
- Screenshot harness that renders documentation images from the real widget
  tree.

### Verified

- `flutter analyze` — no issues.
- `flutter test` — 23 tests passing.
- Release APK built with Flutter 3.50.1, JDK 17, Android SDK 36,
  build-tools 36.0.0 and NDK 28.2.
- Package `com.concretelab.app`, version 1.0.0 (1), min SDK 24, target SDK 36.
- APK signed with the Android debug certificate (test build only).

### Known limitations

- No production signing key has been configured.
- No physical-device installation smoke test has been performed.
- Supplementary cementitious materials, self-compacting concrete and
  mass-concrete thermal requirements are not modelled.
- The project is not licensed for reuse.

[1.0.0]: https://github.com/Rajdeepsut/concretelab/releases/tag/v1.0.0-test.1
