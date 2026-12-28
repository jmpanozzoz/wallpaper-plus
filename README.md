# Wallpaper+

[English](#english) · [Español](#español)

## English

Wallpaper+ is a native macOS menu bar app that spans one wallpaper across your displays. Use it when you want a panorama to continue from one monitor to the next, even if your screens are stacked, rotated, offset or use different Retina scales.

### Install

Requires **macOS 13 or later** on Apple silicon or Intel. Run this in Terminal.

```sh
curl -fsSL https://raw.githubusercontent.com/jmpanozzoz/wallpaper-plus/main/install.sh | /bin/bash
```

The [installer](install.sh) downloads the universal app from [GitHub Releases](https://github.com/jmpanozzoz/wallpaper-plus/releases/latest) and checks the archive before installing it in Applications or `~/Applications`. It needs neither sudo nor Xcode. The release is ad hoc signed and is not notarized by Apple.

### Use

Open **Wallpaper+** and click the two screens and sun in your menu bar. Choose **Choose Image…** and select a wallpaper. Leave the app open to update the crops when you connect, disconnect or rearrange a display. In another Space, use **Reapply Wallpaper** to update that desktop.

### How it works

Wallpaper+ uses the display arrangement from System Settings. It scales the image once to cover their combined bounds and renders each display's section at its own scale. macOS displays the resulting files and keeps them after you quit the app. Wallpaper+ reacts to display-change notifications, reuses existing crops and processes images locally.

To build from source, install Swift 6 via the Xcode Command Line Tools and run `./build.sh`. The app is written to `build/Wallpaper+.app`. Builds using Xcode 26 or later can compile the app icon for the macOS 26 appearance system with `./build.sh --release`.

## Español

Wallpaper+ es una app nativa para la barra de menús de macOS. Extiende un solo fondo por todas tus pantallas para que una panorámica continúe de un monitor al otro, aunque estén apilados, girados, desalineados o tengan distintas escalas Retina.

### Instalación

Requiere **macOS 13 o posterior** en un Mac con Apple silicon o Intel. Ejecutá esto en Terminal.

```sh
curl -fsSL https://raw.githubusercontent.com/jmpanozzoz/wallpaper-plus/main/install.sh | /bin/bash
```

El [instalador](install.sh) descarga la app universal de [GitHub Releases](https://github.com/jmpanozzoz/wallpaper-plus/releases/latest) y verifica el archivo antes de instalarla en Aplicaciones o `~/Applications`. No requiere sudo ni Xcode. La versión publicada tiene firma ad hoc y no está notarizada por Apple.

### Uso

Abrí **Wallpaper+** y hacé clic en las dos pantallas y el sol de la barra de menús. Seleccioná **Elegir imagen…** y elegí un fondo. Dejá abierta la app para que actualice los recortes cuando conectes, desconectes o reordenes una pantalla. En otro Space, usá **Volver a aplicar** para actualizar ese escritorio.

### Cómo funciona

Wallpaper+ usa la disposición de pantallas de Ajustes del Sistema. Escala la imagen una sola vez para cubrir el área total y genera el recorte de cada monitor a su escala. macOS muestra los archivos resultantes y los conserva cuando salís de la app. Wallpaper+ responde a las notificaciones de cambios de pantalla, reutiliza los recortes y procesa las imágenes localmente.

Para compilar el código, instalá Swift 6 con las herramientas de línea de comandos de Xcode y ejecutá `./build.sh`. La app queda en `build/Wallpaper+.app`. Con Xcode 26 o posterior, `./build.sh --release` puede compilar el ícono para el sistema de apariencias de macOS 26.
