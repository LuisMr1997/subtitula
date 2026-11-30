<div align="center">

<img src="docs/images/icon.png" width="112" alt="Ícono de Subtitula">

# Subtitula: subtítulos en vivo y traducción en tiempo real para Mac

**Subtítulos en español, en vivo, de todo lo que suena en tu Mac.**
Teams, Zoom, Meet, YouTube, podcasts o cualquier app: Subtitula escucha su audio, lo transcribe y lo
traduce al español en una barra flotante de Liquid Glass. Todo en tu Mac, gratis y de código abierto.

[![macOS 26+](https://img.shields.io/badge/macOS-26%2B%20Tahoe-black?logo=apple)](docs/INSTALL.md)
[![Apple silicon](https://img.shields.io/badge/Apple%20silicon-M1%2B-555?logo=apple)](docs/INSTALL.md)
[![IA en el equipo](https://img.shields.io/badge/IA-100%25%20local-2ea44f)](SECURITY.md)
[![Versión](https://img.shields.io/github/v/release/LuisMr1997/subtitula)](https://github.com/LuisMr1997/subtitula/releases)
[![Licencia: MIT](https://img.shields.io/badge/licencia-MIT-blue)](LICENSE)

[Sitio web](https://luismr1997.github.io/subtitula/es/) · [English](README.md) ·
[Instalación](docs/INSTALL.md) · [Guía de uso](docs/USER_GUIDE.md) ·
[Solución de problemas](docs/TROUBLESHOOTING.md) · [Arquitectura](docs/ARCHITECTURE.md)

![Subtitula mostrando subtítulos en español de una reunión en inglés en un Mac](docs/images/bar-subtitles.png)

</div>

> La documentación técnica detallada está en inglés para llegar a más colaboradores. Este archivo
> resume lo esencial en español.

## Qué hace

- **Cualquier app.** Escucha todo el audio del Mac o solo una app (solo Teams, solo Chrome…).
  Toma el audio de forma digital, así que funciona con audífonos y AirPods.
- **Privado.** El reconocimiento de voz y la traducción corren en el Neural Engine y la GPU de tu Mac.
  Sin cuentas, sin claves de API; ni el audio ni el texto salen del equipo.
- **Pensado para leer en tiempo real.** El texto se agrega y nunca se reescribe mientras lees.
  Las frases llegan unos 2 segundos después de dichas (medido en un M4).
- **Entran 99 idiomas, sale español.** Whisper detecta el idioma solo; la traducción usa el framework
  Translation de Apple y, si falta un idioma, TranslateGemma de Google.
- **Una app de Mac de verdad.** Vive en la barra de menús, con Liquid Glass, una barra siempre visible
  que se puede arrastrar y funciona sobre apps en pantalla completa, dos estilos de lectura
  (subtítulos o marquesina de una línea) y control fino de la apariencia.

## Requisitos

- Mac con Apple silicon (M1 o posterior). Probado en un M4 con 16 GB.
- macOS 26 Tahoe o posterior.
- Xcode 26 o posterior con el componente Metal Toolchain.
- Unos 4 GB libres para los modelos (se descargan la primera vez).

## Instalación rápida

```sh
git clone https://github.com/LuisMr1997/subtitula.git
cd subtitula
xcodebuild -downloadComponent MetalToolchain     # una sola vez, lo necesita MLX
xcodebuild -scheme Subtitula -configuration Release -derivedDataPath build \
  -skipMacroValidation -skipPackagePluginValidation build
cp -R build/Build/Products/Release/Subtitula.app /Applications/
open /Applications/Subtitula.app
```

Luego haz clic en el ícono de subtítulos de la barra de menús, elige qué escuchar y pulsa
**Empezar a traducir**. macOS pide una vez permiso para grabar el audio del sistema.

Paso a paso completo (firma, permisos, idiomas de Apple): [docs/INSTALL.md](docs/INSTALL.md).

## Preguntas frecuentes

- **¿Funciona en una reunión con audífonos?** Sí. Subtitula toma el audio de la app antes de que llegue
  a los audífonos.
- **¿Puedo traducir una llamada de Teams, Zoom o Google Meet en tiempo real?** Sí. Elige la app de la
  reunión (o todo el Mac) y verás subtítulos en español unos 2 segundos después de que hablen.
- **¿Sirve para YouTube, Netflix, podcasts o clases en línea?** Sí, con cualquier app que reproduzca audio.
- **¿Es gratis? ¿Necesita cuenta o clave de API?** Es gratis y de código abierto (MIT). Sin cuenta, sin
  clave de API y sin suscripción.
- **¿Mi audio se sube a la nube?** No. El reconocimiento de voz (Whisper) y la traducción corren en tu Mac.
- **¿Qué idiomas entiende?** 99 idiomas hablados (inglés, portugués, francés, alemán, italiano, japonés,
  chino, coreano…), con detección automática. La salida es en español.
- **¿En qué se diferencia de los Subtítulos en vivo de macOS?** Esos solo transcriben; Subtitula
  transcribe *y* traduce al español, y te deja elegir qué app escuchar.
- **¿Traduce lo que yo digo?** No. Solo escucha lo que reproducen las apps, no tu micrófono.
- **¿Necesita internet?** Solo para descargar los modelos la primera vez.
- **Se queda en "Descargando…" o no aparece texto.** Revisa [Solución de problemas](docs/TROUBLESHOOTING.md).

## Colaborar

Toda ayuda suma: otros idiomas de destino, la interfaz en inglés, versiones firmadas para descargar,
pruebas en otros Macs. Lee [CONTRIBUTING.md](CONTRIBUTING.md).

## Licencia

[MIT](LICENSE). Los modelos no forman parte del repositorio y tienen sus propias licencias; ver
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
