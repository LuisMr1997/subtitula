# Third-party notices

Subtitula's own source code is under the [MIT License](LICENSE). It depends on the following projects,
fetched by Swift Package Manager at build time (versions from `Package.resolved`).

## Swift packages

| Package | Version | License |
|---|---|---|
| [argmax-oss-swift](https://github.com/argmaxinc/argmax-oss-swift) (WhisperKit) | 1.1.1 | MIT |
| [mlx-swift](https://github.com/ml-explore/mlx-swift) | 0.33.0 | MIT |
| [mlx-swift-lm](https://github.com/ml-explore/mlx-swift-lm) | 3.33.0 | MIT |
| [swift-transformers](https://github.com/huggingface/swift-transformers) | 1.4.0 | Apache 2.0 |
| [swift-huggingface](https://github.com/huggingface/swift-huggingface) | 0.13.0 | Apache 2.0 |
| [swift-jinja](https://github.com/huggingface/swift-jinja) | 3.2.1 | Apache 2.0 |
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) | 1.8.2 | Apache 2.0 |
| [swift-asn1](https://github.com/apple/swift-asn1) | 1.7.5 | Apache 2.0 |
| [swift-collections](https://github.com/apple/swift-collections) | 1.7.6 | Apache 2.0 |
| [swift-crypto](https://github.com/apple/swift-crypto) | 4.5.2 | Apache 2.0 |
| [swift-numerics](https://github.com/apple/swift-numerics) | 1.1.1 | Apache 2.0 |
| [swift-syntax](https://github.com/swiftlang/swift-syntax) | 603.0.2 | Apache 2.0 |
| [EventSource](https://github.com/mattt/EventSource) | 1.6.1 | MIT |
| [yyjson](https://github.com/ibireme/yyjson) | 0.13.0 | MIT |

## Models

The models are **not included** in this repository or in the built app. Subtitula downloads them from
Hugging Face on first use, and they remain under their own terms:

| Model | Source | License |
|---|---|---|
| Whisper large-v3-turbo, Core ML conversion | [argmaxinc/whisperkit-coreml](https://huggingface.co/argmaxinc/whisperkit-coreml), from [openai/whisper](https://github.com/openai/whisper) | MIT |
| TranslateGemma 4B, MLX 4-bit conversion | [mlx-community/translategemma-4b-it-4bit](https://huggingface.co/mlx-community/translategemma-4b-it-4bit), from [google/translategemma-4b-it](https://huggingface.co/google/translategemma-4b-it) | [Gemma Terms of Use](https://ai.google.dev/gemma/terms) |

By using TranslateGemma you agree to the Gemma Terms of Use and its Prohibited Use Policy.

## Apple frameworks

Apple Translation, Core Audio, Core ML, SwiftUI and AppKit are part of macOS and are used under the
terms of the Apple SDK.
