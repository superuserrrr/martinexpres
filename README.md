# MARTIN EXPRES

Juego de trenes en 2D hecho con Godot. Construye una maqueta, coloca paradas y cambia los desvíos mientras el tren recorre una Barcelona de juguete.

## Vapor del mundo · 0.5.0.1 para Windows de 64 bits

**[Descargar el instalador completo (.exe, 51 MB)](https://github.com/superuserrrr/martinexpres/releases/download/v0.5.0-vapor.1/MARTIN-EXPRES-0.5.0-Vapor-Instalador-x64.exe)** · [Novedades y SHA-256](https://github.com/superuserrrr/martinexpres/releases/tag/v0.5.0-vapor.1) · [Código de esta edición](https://github.com/superuserrrr/martinexpres/tree/v0.5.0-vapor.1)

Esta edición de prueba incorpora las seis máquinas de vapor, el tren de la mina, los vagones del taller, las bocinas y el frenazo al juego original 0.5.0. Mantiene el mismo ejecutable del juego. La primera vez lee las maquetas de la 0.5.0 y guarda los cambios en un archivo aparte.

Cierra MARTIN EXPRES, abre el instalador y sigue el asistente. Sirve para instalar desde cero o actualizar la 0.5.0. Abre el juego desde el escritorio o Inicio y busca **VAPOR DEL MUNDO** en la portada.

El instalador nuevo y el juego carecen de firma de confianza. Las [pruebas en Windows Server 2022](https://github.com/superuserrrr/martinexpres/actions/runs/50902256691) verifican la instalación y la actualización. El Control inteligente de aplicaciones de Windows 11 puede bloquearlos. Mantén activas las protecciones del equipo.

## Versión estable original · 0.5.0 para Windows de 64 bits

**[Descargar el instalador original (.exe)](https://github.com/superuserrrr/martinexpres/releases/download/v0.5.0/MARTIN-EXPRES-Instalador.exe)** · [Versión portátil (.zip)](https://github.com/superuserrrr/martinexpres/releases/download/v0.5.0/MARTIN-EXPRES-Portable.zip) · [Sumas SHA-256](https://github.com/superuserrrr/martinexpres/releases/download/v0.5.0/SHA256SUMS.txt)

Vuelve a estar disponible **Corazones de vapor** con el instalador original de la versión 0.5.0. Incluye la locomotora rosa y los tres retos. Puedes jugar con ratón y teclado.

1. Cierra MARTIN EXPRES. Si ya tienes circuitos guardados, copia la carpeta `%APPDATA%\Godot\app_userdata\MARTIN EXPRES` a otro lugar antes de volver a la versión anterior.
2. Abre el instalador y sigue los pasos. Puedes instalarlo sobre la 0.5.3 de 64 bits. Si prefieres el ZIP, extrae la carpeta completa.
3. Abre **MARTIN EXPRES** desde el escritorio. Para elegir una canción, usa **Ajustes → Música de inicio**.

El instalador original carece de firma digital de confianza. Windows 11 puede bloquearlo. Mantén activas las protecciones del equipo.

[Ver la versión 0.5.0 y su código](https://github.com/superuserrrr/martinexpres/releases/tag/v0.5.0) · [Pruebas de instalación y retorno desde la 0.5.3](https://github.com/superuserrrr/martinexpres/actions/runs/50807329714)

Las ediciones de 32 bits y navegador se mantienen en el [archivo de la versión 0.5.3](https://github.com/superuserrrr/martinexpres/releases/tag/v0.5.3).

## Versión de prueba 0.6.0 · Vapor del mundo

[Ver los instaladores y los ZIP para Windows de 32 y 64 bits](https://github.com/superuserrrr/martinexpres/releases/tag/v0.6.0)

Elige una de las seis máquinas de **Vapor del mundo** o conduce el **Tren de la mina**. Prueba los silbatos amarillos antes de salir. Cada uno de los quince vehículos tiene su propio sonido de juguete.

![Seis locomotoras de vapor con el país de origen y un botón para escuchar cada silbato](docs/vapor.png)

## Cómo jugar a Vapor del mundo

1. En **Mi cochera** toca un tren. También puedes usar las flechas, **H** para escucharlo e **Intro** para elegirlo.
2. En el taller coloca las vías y paradas. Pulsa **Vagones** o **9** y elige pasajeros, carbón, contenedores del puerto, mercancías, troncos o una cisterna de agua.
3. Deja hasta ocho vagones en rectas o curvas. Pon uno sobre la locomotora para salir con él. La goma retira el vagón antes que la parada o la vía.
4. Pulsa **Iniciar** y el tren los irá enganchando. Al volver al taller reaparecerán en sus casillas.
5. Con **↑** y **↓** cambias la velocidad. Al bajar desde la máxima se oye el freno. **←** o **→** cambian el próximo desvío, **H** hace sonar la bocina y **Espacio** inicia o pausa el viaje.

![El tren de la mina recoge los vagones mientras pasa por la escuela](docs/mina.png)

En **Retos** puedes recoger vagones en tres niveles, subir al Tibidabo o sincronizar dos trenes futuristas. Puedes jugar con ratón, teclado o pantalla táctil.

La 0.6.0 importa al primer arranque las maquetas de la serie 0.5 y guarda los cambios en un archivo aparte. Para mantener instalada la 0.5.0, extrae el ZIP de la 0.6.0 en otra carpeta. Los ejecutables carecen de firma de confianza y Windows puede bloquearlos. Mantén activas las protecciones.

## Abrir el proyecto

La rama principal contiene la 0.6.0. El código de la descarga original sigue disponible en [v0.5.0](https://github.com/superuserrrr/martinexpres/tree/v0.5.0). Importa `MARTIN-EXPRES/project.godot` con Godot 4.7.2 y pulsa **F5**. Consulta la [guía de compilación y pruebas](MARTIN-EXPRES/README.md) para generar el juego de Windows o de navegador.

El juego funciona sin Internet. Las partidas y la música de inicio que elijas se guardan en el equipo.

Las licencias de los recursos están en [licenses](MARTIN-EXPRES/licenses/).
