# Descargar MARTIN EXPRES 0.5.3

En **Configuración → Sistema → Acerca de → Tipo de sistema** puedes comprobar qué Windows tienes. Usa una sola versión.

| Tu equipo con procesador Intel o AMD | Instalador | Portátil |
|---|---|---|
| Windows 11 o Windows 10 de 64 bits | [Descargar para 64 bits (.exe)](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Instalador-x64.exe) | [ZIP de 64 bits](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Portable-x64.zip) |
| Windows 10 de 32 bits | [Descargar para 32 bits (.exe)](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Instalador-x86.exe) | [ZIP de 32 bits](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Portable-x86.zip) |

Cierra el juego, abre el instalador y pulsa **Instalar**. El acceso directo aparecerá en el escritorio y en el menú Inicio. La actualización conserva las maquetas. Si usas el ZIP, extrae la carpeta completa antes de abrir `MARTIN EXPRES.exe`. Ambos formatos necesitan una gráfica compatible con OpenGL 3.3 o con ANGLE y Direct3D 11.

**Seguridad de Windows.** Estos archivos se distribuyen sin firma digital. SmartScreen puede avisar sobre una descarga nueva. En Windows 11, el Control inteligente de aplicaciones puede bloquearla si no puede verificar el editor. Deja las protecciones activadas. Cambiar entre 32 y 64 bits o usar el ZIP no resuelve ese bloqueo.

Para verificar la descarga, compara el resultado de `Get-FileHash .\MARTIN-EXPRES-Instalador-x64.exe -Algorithm SHA256` en PowerShell con las [sumas SHA-256](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/SHA256SUMS.txt). Sustituye el nombre por el de tu archivo. La suma comprueba la integridad del archivo. La firma digital acredita al editor.

También puedes [descargar la edición de navegador](https://raw.githubusercontent.com/superuserrrr/martinexpres/refs/heads/descargas/MARTIN-EXPRES-Navegador.zip). Extrae el ZIP, abre `MARTIN EXPRES.html` con Edge o Chrome actualizado y pulsa **Subir al tren**. Requiere WebGL 2 y permite jugar sin Internet. Las maquetas se guardan por separado en el navegador. Usa el mismo archivo y perfil para volver a ellas.

[Código fuente](https://github.com/superuserrrr/martinexpres/tree/main) · [Novedades](https://github.com/superuserrrr/martinexpres/releases/latest)
