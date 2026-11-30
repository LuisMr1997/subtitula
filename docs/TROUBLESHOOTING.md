# Troubleshooting

Most problems leave a trace in the system log:

```sh
log stream --predicate 'subsystem == "com.luismarin.Subtitula"' --level info
```

or open **Console.app** and search for `com.luismarin.Subtitula`. Include these lines when you open an issue.

## Build

**Errors that mention `metal` or the Metal Toolchain**
Run `xcodebuild -downloadComponent MetalToolchain` and build again.

**An error asking you to enable or trust the `MLXHuggingFaceMacros` macro**
In Xcode, click the error and choose *Trust & Enable*. From the terminal, add
`-skipMacroValidation -skipPackagePluginValidation`.

**`No signing certificate "…" found`**
`Config/Signing.local.xcconfig` names a certificate that is not in your keychain. Fix the name or
delete the file to go back to ad-hoc signing. See [INSTALL.md › Signing](INSTALL.md#4-signing).

**Package resolution fails or hangs**
Check your connection, then in Xcode use *File › Packages › Reset Package Caches*, or delete the
`build` folder and build again.

## Running

**Nothing appears when I open the app.**
Subtitula lives in the menu bar: look for the captions icon at the top right. Opening the app again
(Finder, Spotlight, Dock) shows the settings and the bar.

**The bar shows nothing while something is playing.**
1. Check the audio permission: **System Settings › Privacy & Security › Screen & System Audio
   Recording**. Subtitula must be allowed. After allowing it, stop and start the translation.
2. Check **Escuchar**: if a specific app is selected, Subtitula only hears that app. Try
   *Todo el audio del Mac*.
3. Some apps (browsers, Electron apps) play audio from a separate helper process, which may not
   be the entry you picked. Use *Todo el audio del Mac* in that case.

**macOS asks for the audio permission after every rebuild.**
Expected with ad-hoc signing. Sign with a stable certificate, see [INSTALL.md › Signing](INSTALL.md#4-signing).
If the permission seems stuck, reset it with `tccutil reset All com.luismarin.Subtitula`.

**Stuck on "Descargando Whisper…" or "Descargando TranslateGemma…"**
The first download is large (1.5 GB and 2.1 GB). If the progress does not move, check your connection
and restart Subtitula. If a download fails, the menu shows the error and pressing *Empezar* tries
again.

**Captions are slow or fall behind.**
- Close memory-heavy apps: if the Mac is swapping, the models slow down a lot.
- Use Apple Translation instead of TranslateGemma (*Ajustes › Modelos*).
- Fix the *Idioma original* instead of auto-detect.
- Use the *Conversación* reading pace.

**Wrong language detected on short phrases.**
Set *Idioma original* to the language being spoken.

**Repeated or invented phrases during music or silence** (for example "Thanks for watching").
Subtitula filters the common Whisper hallucinations; if you find another one, open an issue with the
phrase.

**The bar disappeared.**
Turn on *Mostrar barra* in the menu, or press *Empezar a traducir*, which always shows it.
If it was moved off-screen, choose *Tamaño y posición › Ubicación: Abajo*.

## Reporting a bug

Open an issue with: Mac model and memory, macOS version, Xcode version, what you were listening to,
the expected and actual behavior, and the log lines above.
