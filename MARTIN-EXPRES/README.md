# MARTIN EXPRES

Juego 2D local para Windows de 32 y 64 bits. La carpeta `MARTIN-EXPRES` contiene el proyecto de Godot 4.7.2 estable y sus recursos. La guía para familias está en `package/LEEME.txt`.

## Estructura

- `src/railway.gd` define las conexiones de la cuadrícula, las agujas, los puentes, el muestreo de cada vagón en el recorrido y la serialización.
- `src/ui.gd`, `src/table.gd` y `src/screens.gd` dibujan las pantallas con las piezas de los atlas de `art`.
- `src/game.gd` coordina entrada de ratón, táctil y teclado, estados, sonidos, guardado y retos.
- `src/sounds.gd` carga sonidos y voz de `audio`. El diésel usa `gas.wav` al elegirlo y `diesel.wav` al arrancar. Sus vagones proceden de `puerto.png`.
- Los tres tableros se guardan en `user://mis_maquetas_06.json`. El respaldo se llama `mis_maquetas_06.json.bak`. Las pruebas de persistencia emplean un archivo distinto.

## Compilar Windows

Desde la raíz del repositorio instala Python 3.10 o posterior, Godot 4.7.2 estable con las plantillas oficiales de Windows y NSIS 3.11 con los destinos Unicode x86 y amd64. Los comandos `godot` y `makensis` deben estar disponibles en el PATH. También puedes definir las variables `GODOT` y `MAKENSIS` con las rutas de los ejecutables.

```powershell
py -3 -m unittest discover -s package/tests -v
.\package\publicar.ps1 -Arch both -Salida builds\public-0.6.0
```

En Linux, usa `bash package/prepare.sh --arch both --output builds/public-0.6.0`. En cualquier plataforma, el programa que orquesta la publicación es `package/release.py`. Se puede elegir `x64`, `x86` o `both`. Usa un directorio de salida nuevo para conservar las compilaciones anteriores.

El programa importa el proyecto, ejecuta las cinco pruebas de Godot y exporta los perfiles **Windows Desktop** (x64) y **Windows x86** (32 bits). Comprueba versión, icono, arquitectura PE y edición antes de invocar NSIS. Después compara el contenido de cada ZIP con los archivos del instalador en la carpeta de preparación y genera `SHA256SUMS.txt`. Los portátiles incluyen el ejecutable, el PCK, la guía y las licencias. Mantén juntos el EXE y el PCK.

El instalador trabaja en el perfil del usuario. Guarda temporalmente los archivos antiguos durante la actualización y los restaura si falla el reemplazo. El código de salida 2 indica un archivo bloqueado, 3 indica problemas con los accesos o el registro, 4 indica que la instalación no se completó y 5 que es necesario conservar la carpeta de recuperación. La desinstalación respeta las maquetas.

### Gráficos

Ambos perfiles usan GL Compatibility. El motor intenta OpenGL 3.3 y el proyecto habilita `rendering/gl_compatibility/fallback_to_angle`. La opción de exportación `application/export_angle=0` deja la copia de bibliotecas adicionales en automático. El valor 1 la fuerza y el 2 la omite. `application/export_d3d12=2` omite los componentes opcionales de D3D12.

Son ajustes distintos. El [exportador de Godot](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/windows/export/export_plugin.cpp#L254) elige qué copiar y el [motor de Windows](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/windows/display_server_windows.cpp#L8153) decide el controlador al iniciar. Se verificó el arranque de x64 en Wine con `--rendering-driver opengl3` y con `--rendering-driver opengl3_angle`. Wine queda fuera del cambio automático de controlador. Falta comprobar ese cambio en una gráfica Windows sin OpenGL 3.3.

### Firma de código

Los archivos publicados en 0.6.0 carecen de firma. Para generar una versión con firma Authenticode en Windows instala SignTool del SDK, ponlo en el PATH o define `MARTIN_SIGNTOOL`. Asigna a `MARTIN_TIMESTAMP_URL` el servicio RFC 3161 del proveedor. Configura **un solo** proveedor de firma de confianza pública.

- Para un certificado de firma de código en el almacén personal, usa `MARTIN_CERT_SHA1` con su huella de 40 caracteres hexadecimales. La huella identifica el certificado. El resumen de firma y el sello de tiempo usan SHA-256.
- Para [Azure Artifact Signing](https://learn.microsoft.com/azure/artifact-signing/how-to-signing-integrations), autentica al publicador con permisos sobre el perfil. Define `MARTIN_SIGN_DLIB` con la ruta absoluta de `Azure.CodeSigning.Dlib.dll` de la misma arquitectura que SignTool y `MARTIN_SIGN_METADATA` con la ruta absoluta al JSON que contiene `Endpoint`, `CodeSigningAccountName` y `CertificateProfileName`. Mantén credenciales y metadatos fuera de Git.

```powershell
.\package\publicar.ps1 -Arch both -Firmar -Salida builds\firmado-0.6.0
```

El modo firmado exige las credenciales configuradas antes de exportar. Omite el cambio manual de la suma PE. NSIS invoca el mismo Python de la compilación para firmar una vez cada archivo en orden, primero el juego, después el desinstalador y finalmente el instalador. Cada firma pasa por `signtool verify /pa /all /tw`. Si una firma, su verificación o el empaquetado fallan, se cancela la publicación. El ZIP lleva el juego ya firmado y tiene su propia suma SHA-256.

Se probaron las rutas y el orden de las llamadas con sustitutos locales. Quedan pendientes la firma con identidad de confianza y la descarga en Windows 11 con el [Control inteligente de aplicaciones](https://learn.microsoft.com/windows/apps/develop/smart-app-control/code-signing-for-smart-app-control) activo. SmartScreen también tiene en cuenta la reputación de la descarga.

### Separación de ediciones

La misma validación se aplica en Windows y en el navegador. La edición pública rechaza el MP3 de portada, sus metadatos de importación, un nombre personalizado o cambios en la voz de la locomotora rosa. Antes de publicar comprueba también el contenido del PCK. Si se cambia intencionadamente la voz genérica hay que revisar su suma en `package/edition.py`.

Para una copia local separada, importa `audio/portada.mp3` y configura `pink_name` en la sección `[trains]` del proyecto. Usa `-Familiar` en PowerShell o `--private` en los scripts de Python. Guarda los resultados en otra carpeta. La música elegida desde Ajustes tiene prioridad sobre la portada y termina al pulsar Jugar.


### Juego de navegador en un solo archivo

Desde la raíz, importa primero el proyecto con `godot --headless --path MARTIN-EXPRES --import`. Usa Python 3.10 o posterior y la plantilla oficial de Godot 4.7.2 para web sin hilos. Sustituye la ruta de la plantilla por la que tengas en tu equipo.

```sh
python3 package/web/build.py /ruta/web_nothreads_release.zip builds/MARTIN-EXPRES.html
```

El HTML incluye el motor, los procesadores de audio, las licencias y el paquete de juego. El botón de entrada inicia el sonido mediante un gesto del jugador. La opción de música lee únicamente el archivo que elige el jugador. El guardado depende de IndexedDB. Cambiar de navegador, usar un perfil privado o borrar sus datos puede hacer que dejes de ver las maquetas.

## Mantenimiento 0.5.1

`src/save_store.gd` valida cada mesa y conserva el original dañado antes de reanudar el guardado. Las mesas válidas tienen preferencia sobre las copias anteriores. El circuito de cada reto se prepara aparte. Los cambios de pantalla y el inicio de una partida ya no guardan el circuito del reto en el taller.

## Pruebas independientes

Tras importar el proyecto con Godot, ejecuta desde la raíz un comando por prueba. Las pruebas de guardado y audio usan carpetas temporales propias.

```sh
godot --headless --path MARTIN-EXPRES --import
for suite in rails saving intro animation check world; do
    godot --headless --path MARTIN-EXPRES -s res://tests/$suite.gd || exit 1
done
python3 -m unittest discover -s package/tests -v
```

Para capturar imágenes del banco de pruebas, define `MARTIN_CAPTURE` con la ruta de una carpeta existente y ejecuta la prueba `check` con pantalla. El guion `package/tests/windows.py` requiere una máquina temporal de GitHub Actions. Descarga el editor de la arquitectura elegida y el instalador público de 0.6.0 con hashes fijos. Comprueba las pruebas de Godot, la instalación, el arranque, el bloqueo del PCK durante una actualización y la desinstalación. Los procesos x86 en Windows Server x64 usan WOW64. Sigue pendiente la matriz de equipos físicos, incluido Windows 10 de 32 bits.

## Novedades de la versión 0.6

La cochera ofrece seis locomotoras en **Vapor del mundo**, el tren de la mina y tres modelos eléctricos. Los quince vehículos tienen sonidos propios. Pulsa **H** para probarlos. Las máquinas se inspiran en trenes reales con tamaños adaptados a la maqueta. Los sonidos son recreaciones sintéticas.

En el taller, **9** abre la bandeja de seis vagones. La capa `wagons` admite ocho por mesa. El recorrido recoge los vagones de su propia copia y los añade a la cola en orden de paso. Al retirar uno con la goma, la vía y la parada se conservan. La primera partida importa `mis_maquetas.json` de la serie 0.5 sin modificarlo.

La prueba `world` cubre selección, arrastre, teclado, enganche, guardado y sonido. Para obtener capturas durante la prueba con pantalla, indica una carpeta existente en `WORLD_CAPTURE`.

## Novedades de la versión 0.5

La última fila de la cochera permite elegir la locomotora rosa. Tiene ténder, coche de pasajeros, silbato y corazones de vapor. La selección queda guardada junto a las maquetas. El botón **Retos** está en la parte superior de la cochera.

## Novedades de la versión 0.4

Las paradas tienen su propia capa y conservan la forma de las vías. Las maquetas anteriores se convierten al abrirlas. Hay seis paradas, un tranvía articulado y tres circuitos de recogida de vagones. Pulsa **Pitar** o **H** durante el viaje. En ajustes puedes elegir una melodía local de portada y desactivar los efectos intensos con el movimiento suave.

La música elegida solo se copia en la carpeta local del usuario. La prueba `godot --headless --script res://tests/intro.gd` comprueba la importación, la salida de la portada y que la música no se repita.

## Tablero

El tablero tiene 18 columnas y 9 filas. Los circuitos de ejemplo, el reto de los vagones y las miniaturas usan el nuevo tamaño. Las maquetas personalizadas de las versiones 0.1 y 0.2 conservan todas sus piezas y la posición de salida. Solo los modelos de ejemplo intactos se amplían automáticamente.

Cada desvío conserva su lado al girar y guarda la posición inicial de la palanca. Se puede ajustar antes de arrancar o durante la marcha. Las paradas tienen su propia capa sobre la cuadrícula. Los nombres de las estaciones y de los monumentos se pueden escuchar sin conexión. La cochera permite escoger AVE, iryo o Rodalies como tren eléctrico. En el Maglev y el Hyperloop, el acelerador selecciona la velocidad máxima en un toque.

Las maquetas de la versión 0.1 se conservan al instalar la actualización. Las estaciones originales siguen siendo Sants y el eléctrico original corresponde a Rodalies. El archivo de guardado de la versión 0.2 incluye el modelo eléctrico y el identificador de cada parada.

Cada maqueta admite un convoy activo. Los puentes representan pasos a distinta altura y el tramo de túnel es recto. El descarrilamiento cómico se produce al encontrar una vía ausente o incompatible. Los escenarios combinan monumentos de Barcelona a escala de juguete. El Hyperloop figura como propuesta de futuro.
