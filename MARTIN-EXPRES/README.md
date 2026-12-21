# MARTIN EXPRES

Juego 2D local para Windows x64. La carpeta `MARTIN-EXPRES` contiene el proyecto de Godot 4.7.2 estable y sus recursos. La guía para familias está en `package/LEEME.txt`.

## Estructura

- `src/railway.gd` define las conexiones de la cuadrícula, las agujas, los puentes, el muestreo de cada vagón en el recorrido y la serialización.
- `src/ui.gd`, `src/table.gd` y `src/screens.gd` dibujan las pantallas con las piezas de los atlas de `art`.
- `src/game.gd` coordina entrada de ratón, táctil y teclado, estados, sonidos, guardado y retos.
- `src/sounds.gd` carga sonidos y voz de `audio`. El diésel usa `gas.wav` al elegirlo y `diesel.wav` al arrancar. Sus vagones proceden de `puerto.png`.
- Los tres tableros se guardan en `user://mis_maquetas.json`. El respaldo se llama `mis_maquetas.json.bak`. Las pruebas de persistencia emplean un archivo distinto.

## Reproducir la compilación

Abre `project.godot` con Godot 4.7.2 y sus plantillas oficiales de exportación. La opción de exportación es **Windows Desktop**. El ejecutable y el archivo PCK deben permanecer juntos.

En Linux, desde la raíz que contiene el proyecto y `package`, instala Godot con sus plantillas de Windows, Python 3 y NSIS 3.11. Ejecuta `bash package/prepare.sh`. NSIS utiliza el icono fijo `package/Panot.ico`. El empaquetado comprueba que las versiones del proyecto, el perfil, el instalador y la guía coinciden. La aplicación no solicita credenciales ni consulta servicios externos.

El perfil x86_64 usa GL Compatibility con OpenGL 3.3 y permite el mecanismo de reserva ANGLE de Godot. En Godot 4.7.2, los valores 0, 1 y 2 de `export_angle` y `export_d3d12` significan automático, sí y no. Usamos 2 para ambos. Controlan la copia de bibliotecas adicionales al exportar. No cambian el renderizador. El motor y el controlador gráfico se inicializan antes de que arranque el código del juego.

### Juego de navegador en un solo archivo

Desde la raíz, importa primero el proyecto con `godot --headless --path MARTIN-EXPRES --import`. Usa Python 3.10 o posterior y la plantilla oficial de Godot 4.7.2 para web sin hilos. Sustituye la ruta de la plantilla por la que tengas en tu equipo.

```sh
python3 package/web/build.py /ruta/web_nothreads_release.zip builds/MARTIN-EXPRES.html
```

El HTML incluye el motor, los procesadores de audio, las licencias y el paquete de juego. El botón de entrada inicia el sonido mediante un gesto del jugador. La opción de música lee únicamente el archivo que elige el jugador. El guardado depende de IndexedDB. Cambiar de navegador, usar un perfil privado o borrar sus datos puede hacer que dejes de ver las maquetas.

### Firmar una distribución de Windows

La firma requiere un certificado de firma de código reconocido por Windows y acceso a su clave desde el almacén personal del usuario que publica. La compilación normal genera archivos sin firmar. Para una publicación firmada, prepara una exportación nueva en `builds/Portable` con los mismos archivos que en `prepare.sh` y ejecuta `python package/packaging.py` antes de firmar.

En Windows, con Python, NSIS y SignTool del SDK de Windows en el PATH, define `MARTIN_CERT_SHA1` con la huella del certificado y `MARTIN_TIMESTAMP_URL` con la URL RFC 3161 del proveedor. Ejecuta `makensis /DSIGN_RELEASE package\installer.nsi` desde la raíz. NSIS firma el juego antes de incluirlo, después el desinstalador y finalmente el instalador. Se comprueba cada firma con SignTool. Si hay un error, descarta esa compilación. Crea el ZIP portátil a partir de la carpeta firmada. Conserva las claves fuera del repositorio.

## Mantenimiento 0.5.1

`src/save_store.gd` valida cada mesa y conserva el original dañado antes de reanudar el guardado. Las mesas válidas tienen preferencia sobre las copias anteriores. El circuito de cada reto se prepara aparte. Los cambios de pantalla y el inicio de una partida ya no guardan el circuito del reto en el taller.

Para una compilación local con música propia, importa `audio/portada.mp3` antes de exportar. Es un recurso opcional excluido de Git. La selección de Ajustes tiene prioridad y la música termina al salir de la portada.

## Pruebas independientes

Dentro de la carpeta del proyecto, ejecuta `godot --headless --import` y después `godot --headless --script res://tests/rails.gd`, `godot --headless --script res://tests/saving.gd` y `godot --headless --script res://tests/check.gd`. Para capturar imágenes del banco de pruebas, define `MARTIN_CAPTURE` con la ruta absoluta de una carpeta existente y ejecuta la última orden con pantalla virtual en lugar de `--headless`.

## Novedades de la versión 0.5

La séptima fila de la cochera permite elegir la locomotora rosa. Tiene ténder, coche de pasajeros, silbato y corazones de vapor. La selección queda guardada junto a las maquetas. El botón **Retos** está en la parte superior de la cochera.

## Novedades de la versión 0.4

Las paradas tienen su propia capa y conservan la forma de las vías. Las maquetas anteriores se convierten al abrirlas. Hay seis paradas, un tranvía articulado y tres circuitos de recogida de vagones. Pulsa **Pitar** o **H** durante el viaje. En ajustes puedes elegir una melodía local de portada y desactivar los efectos intensos con el movimiento suave.

La música elegida solo se copia en la carpeta local del usuario. La prueba `godot --headless --script res://tests/intro.gd` comprueba la importación, la salida de la portada y que la música no se repita.

## Tablero

El tablero tiene 18 columnas y 9 filas. Los circuitos de ejemplo, el reto de los vagones y las miniaturas usan el nuevo tamaño. Las maquetas personalizadas de las versiones 0.1 y 0.2 conservan todas sus piezas y la posición de salida. Solo los modelos de ejemplo intactos se amplían automáticamente.

Cada desvío conserva su lado al girar y guarda la posición inicial de la palanca. Se puede ajustar antes de arrancar o durante la marcha. Las estaciones de Sants, Cornellà y Escola Sagrada Família ocupan una pieza recta. Los nombres de las estaciones y de los monumentos se pueden escuchar sin conexión. La cochera permite escoger AVE, iryo o Rodalies como tren eléctrico. En el Maglev y el Hyperloop, el acelerador selecciona la velocidad máxima en un toque.

Las maquetas de la versión 0.1 se conservan al instalar la actualización. Las estaciones originales siguen siendo Sants y el eléctrico original corresponde a Rodalies. El archivo de guardado de la versión 0.2 incluye el modelo eléctrico y el identificador de cada parada.

Cada maqueta admite un convoy activo. Los puentes representan pasos a distinta altura y el tramo de túnel es recto. El descarrilamiento cómico se produce al encontrar una vía ausente o incompatible. Los escenarios combinan monumentos de Barcelona a escala de juguete. El Hyperloop figura como propuesta de futuro.
