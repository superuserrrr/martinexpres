"""Verify the original 0.5.0 public downloads in a disposable Windows profile."""
import json
import os
from pathlib import Path
import sys
import tempfile
import time
from zipfile import ZipFile

from windows import download, run, snapshot, sha256

DOWNLOADS = "b597c484ac6237f4494a6203843477fc9e948c27"
INSTALLERS = {
    "x64": "6126b5f3b2965abb2702356b3e504b137dedb0856306e4e3b9665ee0ff9d231d",
    "x86": "414080cb01aa15a9a16f71f9ead117d838b5c464a1b9735a7fcd2b9fe663a723",
}
SOURCE = "https://raw.githubusercontent.com/superuserrrr/martinexpres/"
ORIGINAL = "942827d02b67f8da08671f0b1bfc9695896668d5"
SETUP = "5377276379796207fe07485af4cc5b69e3c13c8934ea31a69c19397f4365aefa"
PORTABLE = "acf675af5c4d5ce0f2df667779a3a0f166b66853ea17ef6608b36553588945d3"


def verify(work):
    app = Path(os.environ["LOCALAPPDATA"]) / "Programs/MartinExpres"
    folder = Path(os.environ["APPDATA"]) / "Godot/app_userdata/MARTIN EXPRES"
    if app.exists() or folder.exists():
        raise RuntimeError("Se necesita un usuario de prueba sin datos previos.")
    old = work / "MARTIN-EXPRES-Instalador.exe"
    zip_path = work / "MARTIN-EXPRES-Portable.zip"
    current = work / "MARTIN-EXPRES-Instalador-x64.exe"
    download(f"{SOURCE}{ORIGINAL}/{old.name}", old, sha256, SETUP)
    download(f"{SOURCE}{ORIGINAL}/{zip_path.name}", zip_path, sha256, PORTABLE)
    download(f"{SOURCE}{DOWNLOADS}/{current.name}", current, sha256, INSTALLERS["x64"])
    exe = app / "MARTIN EXPRES.exe"
    remove = app / "Desinstalar.exe"
    args = ("--headless", "--audio-driver", "Dummy", "--quit-after", "30")

    def check_installed():
        with ZipFile(zip_path) as files:
            for name in files.namelist():
                path = app / name.removeprefix("MARTIN EXPRES/")
                if files.read(name) != path.read_bytes():
                    raise RuntimeError(f"No coincide el archivo {name}")
        if "0.5.0" not in (app / "LEEME.txt").read_text(encoding="utf-8").splitlines()[0]:
            raise RuntimeError("Versión inesperada.")
        run(exe, *args)

    def uninstall():
        run(remove, "/S")
        for _ in range(120):
            if not any(path.exists() for path in (exe, remove, app / "MARTIN EXPRES.pck")):
                return
            time.sleep(0.25)
        raise RuntimeError("Desinstalación incompleta.")

    run(old, "/S")
    check_installed()
    uninstall()
    print("0.5.0 · Instalación limpia, comparación del ZIP, arranque y desinstalación correctos.")
    run(current, "/S")
    folder.mkdir(exist_ok=True, parents=True)
    save = folder / "mis_maquetas.json"
    backup = folder / "mis_maquetas.json.bak"
    layouts = [{"cells": [[x, y, 0, 0, 0] for x in range(3)],
                "stops": [[1, y, y]], "start": [0, y, 0]} for y in range(3)]
    for target, slot in ((save, 2), (backup, 1)):
        target.write_text(json.dumps({"version": 4, "layouts": layouts, "slot": slot, "train": 6}),
                          encoding="utf-8")
    run(exe, *args)
    expected = snapshot([save, backup])
    run(old, "/S")
    if snapshot(expected) != expected:
        raise RuntimeError("La instalación modificó las partidas.")
    check_installed()
    uninstall()
    if snapshot(expected) != expected:
        raise RuntimeError("El arranque o la desinstalación modificaron las partidas.")
    print("0.5.3 a 0.5.0 · Arranque correcto y conservación del guardado y su copia.")


if __name__ == "__main__":
    if sys.platform != "win32" or os.getenv("GITHUB_ACTIONS") != "true" or os.getenv("RUNNER_ENVIRONMENT") != "github-hosted":
        sys.exit("Solo para máquinas temporales de GitHub Actions.")
    with tempfile.TemporaryDirectory(prefix="versión anterior ") as tmp:
        verify(Path(tmp))
