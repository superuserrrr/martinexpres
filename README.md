# MARTIN EXPRES

Juego de trenes en 2D hecho con Godot. Construye una maqueta, coloca paradas y cambia los desvíos mientras el tren recorre una Barcelona de juguete.

## Descargar MARTIN EXPRES 0.5.3

En **Configuración → Sistema → Acerca de → Tipo de sistema** puedes comprobar qué Windows tienes. Usa una sola versión.

| Tu equipo con procesador Intel o AMD | Instalador | Portátil |
|---|---|---|
| Windows 11 o Windows 10 de 64 bits | [Descargar para 64 bits (.exe)](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Instalador-x64.exe) | [ZIP de 64 bits](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Portable-x64.zip) |
| Windows 10 de 32 bits | [Descargar para 32 bits (.exe)](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Instalador-x86.exe) | [ZIP de 32 bits](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Portable-x86.zip) |

Cierra el juego, abre el instalador y pulsa **Instalar**. El acceso directo aparecerá en el escritorio y en el menú Inicio. La actualización conserva las maquetas. Si usas el ZIP, extrae la carpeta completa antes de abrir `MARTIN EXPRES.exe`. Ambos formatos necesitan una gráfica compatible con OpenGL 3.3 o con ANGLE y Direct3D 11.

**Seguridad de Windows.** Estos archivos se distribuyen sin firma digital. SmartScreen puede avisar sobre una descarga nueva. En Windows 11, el Control inteligente de aplicaciones puede bloquearla si no puede verificar el editor. Deja las protecciones activadas. Cambiar entre 32 y 64 bits o usar el ZIP no resuelve ese bloqueo.

Para verificar la descarga, compara el resultado de `Get-FileHash .\MARTIN-EXPRES-Instalador-x64.exe -Algorithm SHA256` en PowerShell con las [sumas SHA-256](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/SHA256SUMS.txt). Sustituye el nombre por el de tu archivo. La suma comprueba la integridad del archivo. La firma digital acredita al editor.

También puedes [descargar la edición de navegador](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Navegador.zip). Extrae el ZIP, abre `MARTIN EXPRES.html` con Edge o Chrome actualizado y pulsa **Subir al tren**. Requiere WebGL 2 y permite jugar sin Internet. Las maquetas se guardan por separado en el navegador. Usa el mismo archivo y perfil para volver a ellas.

[Ver las novedades de la última versión](https://github.com/superuserrrr/martinexpres/releases/latest) · [Sumas de verificación SHA-256](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/SHA256SUMS.txt)

![Locomotora rosa soltando corazones de vapor en el Tibidabo](docs/tibidabo.png)

## Cómo jugar

1. Elige uno de los siete vehículos de **Mi cochera**. La locomotora rosa de la última fila suelta corazones de vapor.
2. Coloca piezas en la cuadrícula. Las paradas se pueden poner sobre una vía o a su lado.
3. Pulsa **Iniciar**. Toca una palanca roja para cambiar de ruta y **Pitar** para hacer sonar el tren.
4. En **Retos** puedes recoger vagones en tres niveles, subir al Tibidabo o sincronizar dos trenes futuristas.

Usa **Espacio** para iniciar o pausar, **↑** y **↓** para regular la velocidad, **←** o **→** para cambiar el próximo desvío y **H** para pitar.

Puedes jugar con ratón y teclado en un PC de sobremesa o un portátil. La pantalla táctil es opcional. Pulsa **Tab** en la cochera para abrir **Retos** y elige con las flechas e **Intro**.

![Tranvía verde en un circuito con desvíos y estaciones](docs/tranvia.png)

## Abrir el proyecto

Importa `MARTIN-EXPRES/project.godot` con Godot 4.7.2 y pulsa **F5**. Consulta la [guía de compilación y pruebas](MARTIN-EXPRES/README.md) para generar el juego de Windows o de navegador.

El juego funciona sin Internet. Las partidas y la música de inicio que elijas se guardan en el equipo.

Las licencias de los recursos están en [licenses](MARTIN-EXPRES/licenses/).
