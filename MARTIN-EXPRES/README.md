# MARTIN EXPRES · 0.5.0.1

Esta rama parte de la etiqueta v0.5.0, commit 034b239. Conserva el proyecto, la escena inicial, la configuración gráfica y el motor de Windows de 64 bits de esa versión. La revisión del instalador es 0.5.0.1. El juego muestra «Vapor del mundo» para identificar la ampliación.

## Instalador único

Usa Godot 4.7.2 estable con sus plantillas, Python 3.10 o posterior y NSIS 3.11. Descarga el [ZIP portátil público de la 0.5.0](https://github.com/superuserrrr/martinexpres/releases/download/v0.5.0/MARTIN-EXPRES-Portable.zip) y guárdalo en la raíz del repositorio. Ejecuta desde esa raíz el siguiente comando.

```sh
python package/packaging.py --base MARTIN-EXPRES-Portable.zip --output builds/vapor
```

El proceso importa recursos, ejecuta las cinco pruebas y exporta el paquete del juego. Comprueba el SHA-256 del ZIP y del ejecutable original, conserva sus licencias y genera un único instalador con su suma de verificación. Usa una carpeta de salida nueva. Puedes indicar las rutas de Godot y NSIS mediante `GODOT` y `MAKENSIS`. La compilación pública rechaza los recursos familiares.

En Windows se puede añadir `--signed` con SignTool del SDK, `MARTIN_TIMESTAMP_URL` y un certificado del almacén personal indicado por `MARTIN_CERT_SHA1`. Para Microsoft Artifact Signing utiliza en su lugar `MARTIN_SIGN_DLIB` y `MARTIN_SIGN_METADATA` con sus rutas absolutas y una cuenta autenticada. Se firma una copia del ejecutable, después el desinstalador y el instalador. Cada firma se verifica antes de continuar. Mantén credenciales y certificados fuera del repositorio. El ejecutable firmado cambiará de huella. Las pruebas de esta entrega comprueban específicamente los binarios sin firmar publicados.

## Guardado y pruebas

El primer inicio lee las tres mesas de `user://mis_maquetas.json` o su copia de respaldo. Los cambios se guardan en `user://mis_maquetas_05_vapor.json`. El desinstalador deja los datos del usuario en el equipo.

Abre `project.godot` con Godot y pulsa F5 para desarrollar. Desde esta carpeta ejecuta `godot --headless --import` y después `godot --headless -s res://tests/world.gd`. Repite con `rails.gd`, `saving.gd`, `intro.gd` y `check.gd`.

El flujo de GitHub Actions instala el programa en una máquina temporal de Windows Server 2022, comprueba los accesos directos, las actualizaciones y la desinstalación y ejecuta las pruebas de Godot. El control de aplicaciones de Windows 11 requiere una comprobación independiente.
