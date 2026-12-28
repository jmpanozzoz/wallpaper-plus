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

Open **Wallpaper+** from Applications or Spotlight. The first launch shows a three-step illustrated tutorial, which you can revisit from the menu. Click the two screens and sun in your menu bar, choose **Choose Image…**, and select a wallpaper. Leave the app open to update the crops when you connect, disconnect or rearrange a display. In another Space, use **Reapply Wallpaper** to update that desktop.

### How it works

Wallpaper+ uses the display arrangement from System Settings. It scales the image once to cover their combined bounds and renders each display's section at its own scale. macOS displays the resulting files and keeps them after you quit the app. Wallpaper+ reacts to display-change notifications, reuses existing crops and processes images locally.

### Resource use

On an Apple M2 running macOS 27.0.1, `top` reported 11 MB of memory and 0.0% CPU during a six-sample idle test, with the tutorial and menu closed. The universal ZIP is about 0.2 MB, compared with 4.36 MB for the [SpreadPaper 1.12.0 ZIP](https://github.com/spreadpaper/SpreadPaper/releases/tag/v1.12.0). The comparison covers download size. Generated wallpapers take additional disk space and rendering briefly uses more resources.

To build from source, install Swift 6 via the Xcode Command Line Tools and run `./build.sh`. The app is written to `build/Wallpaper+.app`. Run `./build.sh --release` to build a universal ZIP and checksum. The menu bar icon follows the system appearance. Building with Xcode 26 or later also enables the layered app icon for dark and tinted appearances on macOS 26 and later.

## Español

Wallpaper+ es una app nativa para la barra de menús de macOS. Extiende un solo fondo por todas tus pantallas para que una panorámica continúe de un monitor al otro, aunque estén apilados, girados, desalineados o tengan distintas escalas Retina.

### Instalación

Requiere **macOS 13 o posterior** en un Mac con Apple silicon o Intel. Ejecutá esto en Terminal.

```sh
curl -fsSL https://raw.githubusercontent.com/jmpanozzoz/wallpaper-plus/main/install.sh | /bin/bash
```

El [instalador](install.sh) descarga la app universal de [GitHub Releases](https://github.com/jmpanozzoz/wallpaper-plus/releases/latest) y verifica el archivo antes de instalarla en Aplicaciones o `~/Applications`. No requiere sudo ni Xcode. La versión publicada tiene firma ad hoc y no está notarizada por Apple.

### Uso

Abrí **Wallpaper+** desde Aplicaciones o Spotlight. El primer inicio muestra un tutorial visual de tres pasos que podés volver a abrir desde el menú. Hacé clic en las dos pantallas y el sol de la barra de menús, seleccioná **Elegir imagen…** y elegí un fondo. Dejá abierta la app para que actualice los recortes cuando conectes, desconectes o reordenes una pantalla. En otro Space, usá **Volver a aplicar** para actualizar ese escritorio.

### Cómo funciona

Wallpaper+ usa la disposición de pantallas de Ajustes del Sistema. Escala la imagen una sola vez para cubrir el área total y genera el recorte de cada monitor a su escala. macOS muestra los archivos resultantes y los conserva cuando salís de la app. Wallpaper+ responde a las notificaciones de cambios de pantalla, reutiliza los recortes y procesa las imágenes localmente.

### Consumo de recursos

En un Apple M2 con macOS 27.0.1, `top` indicó 11 MB de memoria y 0,0 % de CPU durante seis muestras en reposo, con el tutorial y el menú cerrados. El ZIP universal pesa unos 0,2 MB frente a los 4,36 MB del [ZIP de SpreadPaper 1.12.0](https://github.com/spreadpaper/SpreadPaper/releases/tag/v1.12.0). La comparación mide el tamaño de descarga. Los fondos generados ocupan espacio adicional y el procesamiento usa más recursos momentáneamente.

Para compilar el código, instalá Swift 6 con las herramientas de línea de comandos de Xcode y ejecutá `./build.sh`. La app queda en `build/Wallpaper+.app`. Ejecutá `./build.sh --release` para generar un ZIP universal y su suma de verificación. El ícono de la barra de menús sigue la apariencia del sistema. Compilar con Xcode 26 o posterior también habilita el ícono de Aplicaciones por capas para los temas oscuros y tintados de macOS 26 y posteriores.
