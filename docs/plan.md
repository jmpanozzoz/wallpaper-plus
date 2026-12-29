# Wallpaper+ 1.4

## Objetivo

Que una persona con dos pantallas pueda entender qué hace Wallpaper+, probarla con una panorámica incluida y aplicar su primer fondo sin tener que editar imágenes por fuera de la app.

## Entrega

1. **Descubrimiento e instalación.** Mostrar la ventana real en el README y ofrecer el ZIP universal como descarga principal. Mantener el instalador de Terminal como alternativa. La distribución usa firma ad hoc.
2. **Primer fondo.** Abrir la vista previa con una panorámica incluida en instalaciones nuevas. Ajustar zoom y posición sobre la disposición real. Compartir el cálculo del encuadre con los recortes finales y guardar el ajuste seleccionado.
3. **Uso cotidiano.** Ajustar recortes administrados al cambiar pantallas, despertar o entrar en otro Space. Ofrecer reaplicación, inicio al iniciar sesión, un deshacer por sesión y limpieza explícita de copias antiguas. Conservar los JPG que otros Spaces todavía puedan referenciar.
4. **Identidad y mantenimiento.** Mostrar el autor, su portfolio, la versión instalada y la consulta manual de versiones publicadas. Localizar la interfaz en inglés, español, portugués de Brasil y francés, siguiendo las preferencias de macOS.

## Verificación antes de publicar

- Compilar ambas arquitecturas y validar la firma ad hoc del bundle, el ZIP y su suma de verificación.
- Ejecutar `./test.sh` para verificar encuadre, recortes, caché, versiones y sintaxis de traducciones.
- En una cuenta de prueba, aplicar y deshacer un fondo con pantallas apiladas y verticales. Desconectar y reconectar el monitor, salir del reposo y cambiar de Space. Confirmar que un fondo elegido por fuera de Wallpaper+ se conserva.
- Probar inicio al iniciar sesión, actualización desde la versión 1.3, apertura del ZIP descargado desde Finder y ejecución en Intel y macOS 13.
- Tras publicar, pedir a un grupo chico con monitores externos que pruebe la instalación y el primer fondo. Registrar abandonos de instalación, tiempo hasta aplicar el fondo y problemas después de volver al dock.

## Panorámica de ejemplo

[Sample.jpg](../Resources/Sample.jpg) se creó con ImageGen y se convirtió a JPEG para incluirla en la app. La demo se grabó con la ventana de vista previa y una disposición simulada.

> Create an original ultra-wide 3:1 panoramic wallpaper photograph for a macOS multi-monitor app. A Patagonia-inspired turquoise glacial lake, a sweeping ridgeline and distant snowy mountains, with a warm dawn breaking through cool clouds. Compose interesting details throughout the entire width, with quiet water in the lower third and a distinct horizon that makes adjacent crops visibly join up. Photorealistic, calm and natural, no text, no frames, no borders, no screens, no logos.
