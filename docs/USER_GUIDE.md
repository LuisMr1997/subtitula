# User guide

Subtitula's interface is in Spanish. This guide names each control as it appears in the app.

## The menu

Click the captions icon in the menu bar.

<img src="images/menu.png" width="300" alt="Menu">

| Control | What it does |
|---|---|
| **Empezar / Detener traducción** | Starts or stops listening. Starting always shows the bar. |
| ⚙︎ | Opens the settings window. |
| **Escuchar** | What to listen to: *Todo el audio del Mac* or one running app. Switching while listening restarts the capture on the new source. |
| **Idioma original** | *Detectar automáticamente* or a fixed language. Fixing it is slightly faster and avoids wrong detections on very short phrases. |
| **Barra** | *Subtítulos* (two lines) or *Marquesina* (one scrolling line). |
| **Mostrar barra** | Shows or hides the bar without stopping the translation. |
| **Fijar barra** | Clicks pass through the bar, so it can sit on top of a video or a Teams window. Turn it off here to move the bar again. |

## The bar

- **Move it:** drag it anywhere. It remembers the position (*Tamaño y posición › Ubicación: Libre*).
- **Hover it:** buttons appear to pause/resume, open the appearance settings, or hide the bar.
- It stays above full-screen apps and on every desktop (Space).
- While someone is talking, a small waveform pulses at the left.

**Subtítulos.** The newest Spanish line is at the bottom; the previous line moves up and fades.
Optionally the original text and language are shown below (*Lectura › Mostrar idioma y texto original*).

**Marquesina.** One line that scrolls from right to left at a steady base speed. It speeds up
automatically when it falls behind, so it never lags more than a few words.

## Settings

<img src="images/settings-general.png" width="560" alt="Settings window">

| Pane | Highlights |
|---|---|
| **General** | Audio source and language; show in Dock; *Crear en el Escritorio* adds a desktop shortcut; open at login; start translating when the app opens. |
| **Lectura** | Subtitles or marquee, marquee speed, reading pace: *Conversación* shows short phrases as soon as they are stable (lowest latency); *Frases completas* waits for whole sentences (more context, better translation, about one second slower). |
| **Apariencia** | Live preview; quick styles (*Glass oscuro*, *Glass claro*, *Cine*, *Contraste*); Liquid Glass, clear glass or solid background; tint, opacity, corners, font size, bold, text color. *Restablecer apariencia* restores every bar setting. |
| **Tamaño y posición** | Exact width (slider + stepper), font size, position: bottom, top or free. |
| **Modelos** | Translation engine, Apple language packs (download from here), model status and size, *Mostrar en Finder*. |

Every change applies immediately, also while translating.

## Choosing the translation engine

| | Apple Translation (default) | TranslateGemma 4B |
|---|---|---|
| Speed | Faster | 1–2 s per phrase on an M4 |
| Memory | Low | 2–3 GB extra while loaded |
| Quality | Good, more literal | Very good with idioms and context |
| Languages | Those with a downloaded pack | 55 languages |

With Apple Translation selected, languages without a pack automatically use TranslateGemma.

## Tips

- **Meetings:** pick the meeting app (Teams, Zoom, your browser) instead of *Todo el audio del Mac*,
  so notification sounds and music are ignored.
- **Headphones:** they don't matter. Subtitula reads the audio before it reaches the output device.
- **Your own voice is not translated,** only what apps play.
- **Fast speakers or videos:** use *Marquesina*, or reduce the font size so more fits.
- **Reading over a video:** turn on *Fijar barra* so the bar doesn't intercept clicks.
