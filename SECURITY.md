# Security and privacy

## What Subtitula accesses

| Resource | Why | Notes |
|---|---|---|
| System audio (macOS "System Audio Recording" permission) | To hear the apps you select | Processed in memory, never written to disk |
| Network | To download the models from Hugging Face on first use | No other network requests, no telemetry, no accounts |
| `~/Library/Application Support/Subtitula`, `~/.cache/huggingface` | Model storage | |
| `UserDefaults` (`com.luismarin.Subtitula`) | Your settings | |

Subtitula does not capture your microphone, does not record or store transcripts, and does not send
audio or text anywhere. Translation with Apple Translation happens on-device once the language pack is
installed.

The app currently runs outside the App Sandbox and is signed ad-hoc by default. Build it from source
you trust.

## Reporting a vulnerability

Please do **not** open a public issue for security problems. Use GitHub's
[private vulnerability reporting](../../security/advisories/new) for this repository
(*Security › Report a vulnerability*). You will get an answer within a few days.

## Supported versions

Only the latest commit on `main` is supported.
