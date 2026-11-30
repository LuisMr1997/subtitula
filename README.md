<div align="center">

<img src="docs/images/icon.png" width="112" alt="Subtitula app icon">

# Subtitula: live subtitles and real-time translation for Mac

**Live Spanish subtitles for anything you hear on your Mac.**
Teams, Zoom, Meet, YouTube, podcasts, any app: Subtitula listens to its audio, transcribes it and
translates it to Spanish in a floating Liquid Glass bar. 100% on-device, free and open source.

[![macOS 26+](https://img.shields.io/badge/macOS-26%2B%20Tahoe-black?logo=apple)](docs/INSTALL.md)
[![Apple silicon](https://img.shields.io/badge/Apple%20silicon-M1%2B-555?logo=apple)](docs/INSTALL.md)
[![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)](Packages/SubtitulaCore)
[![On-device AI](https://img.shields.io/badge/AI-100%25%20on--device-2ea44f)](SECURITY.md)
[![Latest release](https://img.shields.io/github/v/release/LuisMr1997/subtitula)](https://github.com/LuisMr1997/subtitula/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

[Website](https://luismr1997.github.io/subtitula/) · [Español](README.es.md) ·
[Install](docs/INSTALL.md) · [User guide](docs/USER_GUIDE.md) ·
[Troubleshooting](docs/TROUBLESHOOTING.md) · [Architecture](docs/ARCHITECTURE.md)

![Subtitula showing live Spanish subtitles of an English meeting on a Mac](docs/images/bar-subtitles.png)

</div>

## Why Subtitula

- **Any app, not just one.** Listen to the whole Mac or pick a single app (only Teams, only Chrome…).
  Audio is captured digitally, so it works with headphones and AirPods.
- **Private by design.** Speech recognition and translation run locally on the Neural Engine and GPU.
  No account, no API key; no audio or text ever leaves your Mac.
- **Made for reading in real time.** Text is appended, never rewritten while you read. Captions arrive
  in short phrases about 2 seconds after they are spoken (measured on an M4).
- **99 spoken languages in, Spanish out.** Whisper detects the language automatically; translation
  uses Apple's Translation framework and falls back to Google's TranslateGemma for anything else.
- **A real Mac app.** Menu bar app with Liquid Glass, an always-on-top bar you can drag anywhere that
  also works over full-screen apps, two reading styles (subtitles or a one-line marquee) and
  fine-grained appearance controls.

| Subtitles | Marquee |
|---|---|
| ![Subtitles](docs/images/bar-subtitles.png) | ![Marquee](docs/images/bar-marquee.png) |

| Menu | Settings |
|---|---|
| <img src="docs/images/menu.png" width="280" alt="Menu bar popover"> | <img src="docs/images/settings-appearance.png" width="520" alt="Appearance settings"> |

## Requirements

| | |
|---|---|
| Mac | Apple silicon (M1 or later). Tested on an M4 with 16 GB of memory. |
| macOS | 26 Tahoe or later (Liquid Glass, Core Audio process taps). |
| Xcode | 26 or later, with the Metal Toolchain component. Developed with Xcode 27.2. |
| Disk | About 4 GB for the models (Whisper 1.5 GB; TranslateGemma 2.1 GB, only if needed). |

## Quick start

```sh
git clone https://github.com/LuisMr1997/subtitula.git
cd subtitula
xcodebuild -downloadComponent MetalToolchain     # once, needed by MLX
xcodebuild -scheme Subtitula -configuration Release -derivedDataPath build \
  -skipMacroValidation -skipPackagePluginValidation build
cp -R build/Build/Products/Release/Subtitula.app /Applications/
open /Applications/Subtitula.app
```

Click the captions icon in the menu bar, choose what to listen to and press **Empezar a traducir**.
macOS asks once for permission to record system audio.

Prefer Xcode? Open `Subtitula.xcodeproj`, select the **Subtitula** scheme and press ⌘R.
No Apple Developer account is needed. The full walkthrough is in [docs/INSTALL.md](docs/INSTALL.md).

> There are no prebuilt downloads yet: distributing an app requires Apple notarization. The first
> build takes a few minutes (MLX is large); later builds take seconds.

## How it works

```
App audio ──► Core Audio process tap ──► voice activity + chunking ──► Whisper large-v3-turbo
                                                                         (Neural Engine)
                                                                              │
Floating bar ◄── append-only caption feed ◄── translation to Spanish ◄── stable-word commit
                                              (Apple Translation or       (LocalAgreement-2)
                                               TranslateGemma 4B, GPU)
```

Recognition and translation run in parallel, and a word is only shown once two consecutive
recognition passes agree on it, which is why the text never flickers. Details in
[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Privacy

Subtitula only uses the network to download the models from Hugging Face the first time. Audio is
processed in memory and discarded: nothing is written to disk and there is no telemetry. It hears
what your apps play, not your microphone. See [SECURITY.md](SECURITY.md).

## Development

```sh
cd Packages/SubtitulaCore && swift test     # core logic, no models needed, < 1 s
Scripts/run-diagnostics.sh                # end-to-end with real models + latency report
```

Read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

## Roadmap and help wanted

The interface is in Spanish because the app translates into Spanish. Contributions are welcome,
especially:

- other target languages (the pipeline is language-agnostic, the UI assumes Spanish),
- an English localization of the interface (the String Catalog is ready),
- notarized releases and a CI workflow,
- testing on 8 GB Macs and older Apple silicon,
- speaker labels for meetings.

## FAQ

**Can it translate a Microsoft Teams, Zoom or Google Meet call in real time?**
Yes. Pick the meeting app (or the whole Mac) in the menu and Subtitula shows Spanish captions of
what the other people say, about 2 seconds after they speak. It works with headphones and AirPods.

**Does it work with YouTube, Netflix, podcasts or online classes?**
Yes, with any app that plays audio: browsers, video players, podcast apps, course platforms.

**Is it free? Does it need an internet connection or an API key?**
It is free and open source (MIT). No account, no API key, no subscription. The internet is only
used once, to download the speech and translation models.

**Is my audio sent to the cloud?**
No. Whisper speech recognition and the translation run on your Mac. Nothing is uploaded or stored.

**Which languages does it understand?**
Whisper recognizes 99 spoken languages (English, Portuguese, French, German, Italian, Japanese,
Chinese, Korean…) and detects the language automatically. The output is Spanish.

**How is it different from macOS Live Captions?**
Live Captions transcribes, it does not translate. Subtitula transcribes *and* translates to
Spanish, and lets you choose which app to listen to.

**Does it transcribe my microphone?**
No. It only hears what your apps play, not your own voice.

## Credits and license

Subtitula is released under the [MIT License](LICENSE). It builds on
[Whisper](https://github.com/openai/whisper) (OpenAI),
[WhisperKit](https://github.com/argmaxinc/argmax-oss-swift) (Argmax),
[TranslateGemma](https://huggingface.co/google/translategemma-4b-it) (Google),
[MLX Swift](https://github.com/ml-explore/mlx-swift) (Apple) and the Hugging Face Swift libraries.
The models are not part of this repository and keep their own licenses; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
