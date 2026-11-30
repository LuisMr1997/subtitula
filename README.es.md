<div align="center">

# Subtitula

**Subtítulos en español, en vivo, de todo lo que suena en tu Mac.**
Teams, Zoom, Meet, YouTube, podcasts o cualquier app: Subtitula escucha su audio, lo transcribe y lo
traduce al español en una barra flotante de Liquid Glass. Todo en tu Mac, gratis y de código abierto.

[English](README.md) · [Instalación](docs/INSTALL.md) · [Guía de uso](docs/USER_GUIDE.md) ·
[Solución de problemas](docs/TROUBLESHOOTING.md) · [Arquitectura](docs/ARCHITECTURE.md)

![Barra de subtítulos de Subtitula](docs/images/bar-subtitles.png)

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
- **¿Traduce lo que yo digo?** No. Solo escucha lo que reproducen las apps, no tu micrófono.
- **¿Necesita internet?** Solo para descargar los modelos la primera vez.
- **Se queda en "Descargando…" o no aparece texto.** Revisa [Solución de problemas](docs/TROUBLESHOOTING.md).

## Colaborar

Toda ayuda suma: otros idiomas de destino, la interfaz en inglés, versiones firmadas para descargar,
pruebas en otros Macs. Lee [CONTRIBUTING.md](CONTRIBUTING.md).

## Licencia

[MIT](LICENSE). Los modelos no forman parte del repositorio y tienen sus propias licencias; ver
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
