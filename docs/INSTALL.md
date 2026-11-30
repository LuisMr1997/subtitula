# Installing Subtitula

Subtitula is distributed as source code. This guide takes you from a fresh clone to a running app.

1. [Check the requirements](#1-requirements)
2. [Prepare Xcode](#2-prepare-xcode)
3. [Get the code](#3-get-the-code)
4. [Choose how to sign](#4-signing)
5. [Build](#5-build)
6. [First launch](#6-first-launch)
7. [Optional: Apple translation languages](#7-optional-apple-translation-languages)
8. [Updating](#8-updating) · [Uninstalling](#9-uninstalling)

## 1. Requirements

- A Mac with **Apple silicon** (M1 or later). MLX, used by TranslateGemma, does not run on Intel Macs.
- **macOS 26 Tahoe or later.**
- **Xcode 26 or later** from the Mac App Store or developer.apple.com.
- About **4 GB of free disk** for the models and about 2 GB for the build.
- An internet connection the first time, to download the Swift packages and the models.

Memory: Whisper and TranslateGemma together use around 3–4 GB while translating. Subtitula was
developed on a 16 GB M4; 8 GB Macs should work with the Apple translation engine, but this has not
been tested yet. Reports are welcome.

## 2. Prepare Xcode

Open Xcode once so it installs its components and accepts the license, then install the Metal
Toolchain (MLX compiles Metal shaders during the build):

```sh
sudo xcode-select -s /Applications/Xcode.app      # only if you have several Xcode versions
xcodebuild -downloadComponent MetalToolchain
```

## 3. Get the code

```sh
git clone https://github.com/LuisMr1997/subtitula.git
cd subtitula
```

## 4. Signing

You do **not** need an Apple Developer account. By default the app is signed ad-hoc
("Sign to Run Locally"), which is enough to run it on your own Mac.

The only downside: macOS ties the audio permission to the app's signature, and an ad-hoc signature
changes on every build. If you rebuild often and macOS keeps asking for permission again, sign with a
stable certificate:

```sh
cp Config/Signing.local.xcconfig.example Config/Signing.local.xcconfig
security find-identity -v -p codesigning           # lists the certificates you can use
```

Put the certificate name in `Config/Signing.local.xcconfig` (this file is git-ignored). Any of these
works:

- an **Apple Development** certificate from a free or paid Apple account (Xcode › Settings › Accounts);
- a **self-signed certificate**: Keychain Access › Certificate Assistant › Create a Certificate…,
  Identity Type *Self Signed Root*, Certificate Type *Code Signing*.

## 5. Build

### With Xcode

1. Open `Subtitula.xcodeproj`.
2. Wait until Xcode finishes resolving the Swift packages (status bar at the top).
3. Select the **Subtitula** scheme and **My Mac**, then press **⌘R**.

If Xcode asks to trust the `MLXHuggingFaceMacros` macro, choose **Trust & Enable**.

### From the terminal

```sh
xcodebuild -scheme Subtitula -configuration Release -derivedDataPath build \
  -skipMacroValidation -skipPackagePluginValidation build
cp -R build/Build/Products/Release/Subtitula.app /Applications/
```

The first build compiles MLX and takes several minutes; later builds are incremental.
`-skipMacroValidation` trusts the Swift macros of the dependencies without the Xcode dialog.

## 6. First launch

```sh
open /Applications/Subtitula.app
```

1. A captions icon appears in the **menu bar** (Subtitula opens no window at launch). It also shows
   in the Dock unless you turn off *Ajustes › General › Mostrar en el Dock*.
2. Subtitula starts downloading **Whisper** (about 1.5 GB) in the background. The menu shows the
   progress. TranslateGemma (about 2.1 GB) is only downloaded when it is needed.
3. Open the menu, choose **Escuchar** (whole Mac or one app) and press **Empezar a traducir**.
4. macOS asks for permission to **record system audio**. Allow it. You can review it later in
   **System Settings › Privacy & Security › Screen & System Audio Recording**.
5. Play something with speech. The bar shows the Spanish translation after about two seconds.

Model locations:

| Model | Location |
|---|---|
| Whisper large-v3-turbo (Core ML) | `~/Library/Application Support/Subtitula/models` |
| TranslateGemma 4B (MLX, 4-bit) | `~/.cache/huggingface/hub/models--mlx-community--translategemma-4b-it-4bit` |

## 7. Optional: Apple translation languages

The default engine is Apple Translation, which is fast and light on memory. It needs the language
pack for each spoken language. You can download them from Subtitula (**Ajustes › Modelos**) or from
**System Settings › General › Language & Region › Translation Languages**.

Languages without an installed pack are translated with TranslateGemma automatically, so this step is
optional.

## 8. Updating

```sh
git pull
xcodebuild -scheme Subtitula -configuration Release -derivedDataPath build \
  -skipMacroValidation -skipPackagePluginValidation build
pkill -x Subtitula; rm -rf /Applications/Subtitula.app
cp -R build/Build/Products/Release/Subtitula.app /Applications/
```

Your settings and the downloaded models are kept.

## 9. Uninstalling

```sh
pkill -x Subtitula
rm -rf /Applications/Subtitula.app
rm -rf ~/Library/Application\ Support/Subtitula ~/Library/Logs/Subtitula
rm -rf ~/.cache/huggingface/hub/models--mlx-community--translategemma-4b-it-4bit
defaults delete com.luismarin.Subtitula
tccutil reset All com.luismarin.Subtitula      # forgets the audio permission
```

If you enabled *Abrir Subtitula al iniciar sesión*, turn it off first or remove it from
**System Settings › General › Login Items**.
