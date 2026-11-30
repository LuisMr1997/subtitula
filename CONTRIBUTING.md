# Contributing to Subtitula

Thanks for your interest! Issues, ideas, translations and code are all welcome. Discussions can be in
English or Spanish.

## Before you start

- For bugs, search the existing issues first and include the details asked for in the template.
- For new features or larger changes, open an issue to discuss the approach before writing code.
- Be kind: this project follows the [Code of Conduct](CODE_OF_CONDUCT.md).

## Development setup

Follow [docs/INSTALL.md](docs/INSTALL.md) to build the app. Then:

```sh
cd Packages/SubtitulaCore
swift test                       # unit tests for all captioning logic, no models needed
```

```sh
Scripts/run-diagnostics.sh       # builds with DIAGNOSTICS and runs end-to-end checks with real models
```

The diagnostics script synthesizes test audio with `say` (voice *Samantha* and any Brazilian
Portuguese voice; add them in System Settings › Accessibility › Spoken Content if missing), plays it muted and prints the captions and a latency report. It needs the audio permission
and the models, and it uses a separate settings domain, so it never changes your own settings.

Debug builds include the diagnostics automatically. You can also run them from Xcode by adding
arguments to the scheme, for example `--selftest-ui --settings --menu` for UI screenshots
(add `--original --backdrop` for the README bar image, which shows the English source line).

## Where things go

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). In short:

- **Logic without UI, models or Core Audio → `Packages/SubtitulaCore`, with tests.** This is where
  segmentation, the commit policy, phrase formatting, the caption feed, preferences and bar layout live.
- **New recognition or translation engine →** an adapter `actor` in `Subtitula/Recognition` or
  `Subtitula/Translation` that conforms to `SpeechRecognizer` or `Translator`.
- **UI →** `Subtitula/UI/…`, one view per file when it is more than a few lines. Views read shared state
  from the environment; leaf views take plain values.

## Coding guidelines

- Swift 6 with strict concurrency. The app target is main-actor by default: anything called from
  Core Audio, AVFoundation or other system threads must be built in a `nonisolated` context.
- Model engines are actors; loads are single-flight.
- Use `Log` (os.Logger) for logging, never `print` in the app.
- User-visible text is in Spanish and goes through the String Catalog
  (`Text("…")`, `String(localized:)`). Code, comments and identifiers are in English.
- Comments explain *why*, briefly.
- Match the existing style; don't reformat unrelated code.

## Tests

- Every change to `SubtitulaCore` comes with tests (Swift Testing, `@Test`, `#expect`). Write the
  failing test first when fixing a bug.
- Changes to capture, models or the pipeline: run `Scripts/run-diagnostics.sh` and paste the latency
  line in the pull request.
- UI changes: include before/after screenshots.

## Commits and pull requests

- Use [Conventional Commits](https://www.conventionalcommits.org): `feat:`, `fix:`, `docs:`,
  `refactor:`, `test:`, `chore:`.
- Keep pull requests focused and reasonably small; one topic per PR.
- Update the docs and `CHANGELOG.md` (*Unreleased* section) when behavior changes.
- Make sure `swift test` passes and the app builds without new warnings.

## Localization

The interface's source language is Spanish (`Subtitula/Resources/Localizable.xcstrings`). Adding a new
language means adding it in Xcode (*Project › Info › Localizations*) and translating the catalog.
Note that the captions themselves are always translated into Spanish for now.
