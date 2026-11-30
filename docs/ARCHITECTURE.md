# Architecture

Subtitula is split into a **pure Swift package** with all the captioning logic and a **macOS app**
that plugs the real audio, models and UI into it. The package has no dependency on models, Core
Audio or SwiftUI, so it is fully unit tested and runs its tests in a fraction of a second.

## Data flow

```
AudioTapCapture            Core Audio process tap on the selected app(s), converted to 16 kHz mono
      │  [Float] chunks (ordered AsyncStream)
      ▼
CaptionPipeline (actor)    SubtitulaCore
  ├─ SpeechSegmenter       voice activity, cuts at the quietest frame (soft 4 s, hard 7 s)
  ├─ SpeechRecognizer ───► WhisperRecognizer (actor, WhisperKit, Neural Engine)
  ├─ StreamingCommitter    LocalAgreement-2: a word is committed when two hypotheses agree
  ├─ FragmentFormatter     phrase boundaries: sentence end, clause of 3+ words, or 7 words
  └─ Translator ─────────► AppleTranslator / GemmaTranslator (actors) via FallbackTranslator
      │  CaptionEvent.fragment / .speaking
      ▼
CaptioningSession          @Observable, main actor: lifecycle, model loading, CaptionFeed
      │
      ▼
SwiftUI views              bar (NSPanel), menu (MenuBarExtra), settings window
```

Recognition and translation run as two concurrent loops, so Whisper can work on the next chunk while
the previous phrase is being translated. The feed is append-only: committed text is never edited,
which is what keeps the bar readable.

## Source layout

```
Subtitula/                      macOS app target
  App/                        SubtitulaApp (entry point), AppDelegate (composition root),
                              WindowRouter (bar visibility, settings), SystemIntegration (Dock, login item)
  Capture/                    AudioTapCapture, AudioProcesses (running apps with audio), AudioSource
  Recognition/                WhisperRecognizer
  Translation/                AppleTranslator, GemmaTranslator
  Session/                    CaptioningSession
  UI/Bar/                     CaptionPanelController (NSPanel), CaptionBarView, SubtitlesView, MarqueeView
  UI/Menu/                    MenuView, SourceList
  UI/Settings/                SettingsView + one file per pane
  UI/Components/              shared controls (PreciseSlider, SwitchRow, SettingsIcon…)
  Support/                    AppPaths, observation helper, UI extensions of the settings types
  Diagnostics/                end-to-end self-tests, compiled only with the DIAGNOSTICS flag
  Resources/                  asset catalog, Localizable.xcstrings (source language: Spanish)
Packages/SubtitulaCore/         pure logic + tests
  Audio/                      SpeechSegmenter
  Captions/                   CaptionPipeline, StreamingCommitter, FragmentFormatter, CaptionFeed, CaptionEvent
  Ports/                      SpeechRecognizer, Translator, FallbackTranslator
  Preferences/                Preferences (one JSON value in UserDefaults), BarLayout, legacy migration
  Support/                    Log (os.Logger), SpokenLanguage
Config/                       Signing.xcconfig (+ optional git-ignored Signing.local.xcconfig)
Scripts/                      run-diagnostics.sh, measure-lag.py, make-icon.swift
Support/Info.plist            audio-capture usage description
```

## Design decisions

**Ports and adapters.** The pipeline only knows the `SpeechRecognizer` and `Translator` protocols.
The app provides Whisper, Apple Translation and TranslateGemma; the tests provide fakes. Adding a new
engine means writing one adapter.

**Concurrency.** The app target uses Swift 6 with main-actor isolation by default. Each model engine
is an `actor`, and model loading is single-flight so concurrent callers never load a model twice.
The Core Audio IO block is built in a `nonisolated` factory: a closure written inside a main-actor
method would inherit that isolation and crash when Core Audio calls it on its real-time thread.

**State.** `CaptioningSession`, `Preferences`, `WindowRouter` and `SystemIntegration` are
`@Observable` objects created once by `AppDelegate` and injected with `.environment`. The bar's leaf
views take plain values, which keeps them easy to preview.

**Settings.** All user settings live in one Codable value (`preferences.v1` in UserDefaults).
Each field decodes independently and falls back to its default, so a new or unknown value never wipes
the rest. Settings from the first versions (one key per setting) are migrated once.

**Diagnostics.** Self-tests that need real models and audio (`--selftest-file`, `--selftest-live`,
`--selftest-tap`, `--selftest-ui`) are compiled only when `SUBTITULA_EXTRA_CONDITIONS=DIAGNOSTICS`
is set (Debug builds set it). Release builds contain none of that code.

## Models

| Role | Model | Runtime | Why |
|---|---|---|---|
| Speech to text | Whisper large-v3-turbo (`openai_whisper-large-v3-v20240930_turbo`) | WhisperKit, Core ML, Neural Engine | Best accuracy among on-device models for English and Spanish, 99 languages, language detection |
| Translation | Apple Translation | System framework | Fast, low memory |
| Translation | TranslateGemma 4B, 4-bit (`mlx-community/translategemma-4b-it-4bit`) | MLX Swift, GPU | High quality, 55 languages, used as fallback or by choice |

## Latency

Measured with `Scripts/run-diagnostics.sh` on an M4 (16 GB), conversation pace, continuous speech at
about 3.5 words per second: average lag 1.8–2.4 s from a word being spoken to its translation
appearing, 90th percentile under 3.5 s.
