# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org).

## [Unreleased]

## [1.0.0] - 2026-11-30

First public release.

### Added
- Live transcription and Spanish translation of the whole Mac or a single app, using Core Audio
  process taps.
- Whisper large-v3-turbo (WhisperKit) for speech recognition with automatic language detection.
- Apple Translation as the default engine, with automatic fallback to TranslateGemma 4B (MLX) for
  languages without a downloaded pack; TranslateGemma can also be selected directly.
- Append-only, flicker-free captions: stable-word commit (LocalAgreement-2) and short phrases,
  about 2 s from speech to translation on an M4.
- Floating Liquid Glass bar: subtitles or marquee style, draggable, click-through mode, above
  full-screen apps and on every Space.
- Menu bar popover and a settings window (General, Lectura, Apariencia, Tamaño y posición, Modelos,
  Acerca de) with live preview and precise size and position controls.
- Open at login, optional Dock icon and desktop shortcut.
- `SubtitulaCore` Swift package with unit tests, and end-to-end diagnostics with a latency report.
- Configurable code signing: ad-hoc by default, optional local certificate.

[Unreleased]: https://github.com/LuisMr1997/subtitula/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/LuisMr1997/subtitula/releases/tag/v1.0.0
