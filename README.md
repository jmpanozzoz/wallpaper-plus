# Wallpaper+

[English](#english) · [Español](#español)

![Wallpaper+ previews one panoramic image across a laptop and an offset portrait display](docs/preview.jpg)

[Watch the preview demo](docs/preview.mp4) · [Ver la demo](docs/preview.mp4)

## English

One wallpaper across all your Mac displays. Wallpaper+ uses your display arrangement, including vertical, stacked and offset screens, to show where the image lands before you apply it.

### Install

[**Download for macOS**](https://github.com/jmpanozzoz/wallpaper-plus/releases/latest/download/WallpaperPlus-macos.zip) · macOS 13 or later · Apple silicon and Intel

Unzip the download, move **Wallpaper+.app** to Applications, then open it. The app uses an ad hoc signature. If macOS blocks the first launch, see [Apple’s instructions for opening an app from an unidentified developer](https://support.apple.com/en-us/102445).

If you prefer Terminal, you can use the [installer script](install.sh). It downloads the latest release, verifies the archive and installs the app without sudo or Xcode.

```sh
curl -fsSL https://raw.githubusercontent.com/jmpanozzoz/wallpaper-plus/main/install.sh | /bin/bash
```

### Use Wallpaper+ 1.4

1. Open **Wallpaper+** from Applications or Spotlight. The preview starts with an included panorama. You can also choose your own image.
2. Adjust the zoom and drag the photo into place. Select **Apply Wallpaper** to set the background on the current desktop.
3. To change it later, select **Preview Wallpaper…** from the menu bar. **Undo Wallpaper Change** restores the previous wallpaper when the desktop still matches the last apply.

While Wallpaper+ is open, it adjusts crops that belong to the selected wallpaper after display changes, wake or switching Spaces. It preserves separately chosen backgrounds. Use **Reapply Wallpaper** to extend the current photo to a newly added display or another Space with its own wallpaper. The crops keep working after you quit the app. Enable **Open at Login** in the menu if you want Wallpaper+ to keep them in sync after signing in.

The interface follows your Mac’s preferred languages and is available in English, Spanish, Brazilian Portuguese and French. You can choose an app-specific language in **System Settings → General → Language & Region**.

**About Wallpaper+** shows the installed version and the creator’s portfolio. **Check for Updates** queries the public GitHub Releases API and opens the release page when a newer version is available. Image processing runs locally. **Clean Up Old Copies…** removes older imported photo copies while preserving the current photo, the photo needed for Undo and any crops that may still be used by macOS.

### Build and test

Install Swift 6 via the Xcode Command Line Tools and run `./build.sh`. The app is written to `build/Wallpaper+.app`. Use `./build.sh --release` to create the universal ZIP and its SHA-256 checksum. `./test.sh` checks framing, crop dimensions, cache keys, release versions and localization files. Xcode 26 or later enables the layered app icon.

## Español

Un solo fondo para todas tus pantallas de Mac. Wallpaper+ usa la disposición de tus monitores, incluso si están en vertical, apilados o desalineados, para mostrarte dónde va a quedar la imagen antes de aplicarla.

### Instalación

[**Descargar para macOS**](https://github.com/jmpanozzoz/wallpaper-plus/releases/latest/download/WallpaperPlus-macos.zip) · macOS 13 o posterior · Apple silicon e Intel

Descomprimí la descarga, mové **Wallpaper+.app** a Aplicaciones y abrila. La app tiene firma ad hoc. Si macOS bloquea el primer inicio, consultá [las instrucciones de Apple para abrir una app de un desarrollador sin identificar](https://support.apple.com/es-es/102445).

Si preferís la Terminal, podés usar el [script de instalación](install.sh). Descarga la última versión, verifica el archivo e instala la app sin sudo ni Xcode.

```sh
curl -fsSL https://raw.githubusercontent.com/jmpanozzoz/wallpaper-plus/main/install.sh | /bin/bash
```

### Uso de Wallpaper+ 1.4

1. Abrí **Wallpaper+** desde Aplicaciones o Spotlight. La vista previa empieza con una panorámica de ejemplo. También podés elegir tu propia imagen.
2. Ajustá el zoom y arrastrá la foto para encuadrarla. Elegí **Aplicar fondo** para fijarla en el escritorio actual.
3. Para cambiarla después, elegí **Previsualizar fondo…** en la barra de menús. **Deshacer cambio de fondo** recupera el fondo anterior si el escritorio sigue coincidiendo con la última aplicación.

Mientras está abierta, Wallpaper+ ajusta los recortes que corresponden al fondo elegido al cambiar pantallas, salir del reposo o cambiar de Space. Respeta los fondos elegidos por separado. Usá **Volver a aplicar** para extender la foto a una pantalla nueva o a un Space con su propio fondo. Los recortes siguen funcionando cuando salís. Activá **Abrir al iniciar sesión** en el menú si querés que se ajusten después de iniciar sesión.

La interfaz sigue las preferencias de idioma de tu Mac y está disponible en inglés, español, portugués de Brasil y francés. Podés elegir un idioma para la app en **Ajustes del Sistema → General → Idioma y región**.

**Acerca de Wallpaper+** muestra la versión instalada y el portfolio del autor. **Buscar actualizaciones** consulta la API pública de GitHub Releases y permite abrir la publicación cuando hay una versión nueva. Las imágenes se procesan localmente. **Limpiar copias antiguas…** permite borrar copias importadas anteriores y conserva la foto actual, la necesaria para deshacer y los recortes que macOS todavía puede usar.

### Compilación y pruebas

Instalá Swift 6 con las herramientas de línea de comandos de Xcode y ejecutá `./build.sh`. La app queda en `build/Wallpaper+.app`. Usá `./build.sh --release` para generar el ZIP universal y su suma SHA-256. `./test.sh` verifica el encuadre, las dimensiones, la caché, la comparación de versiones y los archivos de idioma. Xcode 26 o posterior habilita el ícono por capas.
