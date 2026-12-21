"""Exercise the public installer on a fresh, disposable GitHub Windows runner."""
import argparse
from contextlib import contextmanager
from hashlib import sha256, sha512
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time
from urllib.request import urlopen
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[2]
DOWNLOADS = "b597c484ac6237f4494a6203843477fc9e948c27"
INSTALLERS = {
    "x64": "6126b5f3b2965abb2702356b3e504b137dedb0856306e4e3b9665ee0ff9d231d",
    "x86": "414080cb01aa15a9a16f71f9ead117d838b5c464a1b9735a7fcd2b9fe663a723",
}
EDITORS = {
    "x64": ("64", "83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993"),
    "x86": ("32", "3762f3a2b9b06521eb41468a713a1c4517470641e33f37d7260fe73ed8c71022185837f9fefbe7b5b2fe4e2cb524e8740600af8f11ff201f79941183271a8342"),
}


def download(url, output, digest, expected):
    for attempt in range(3):
        try:
            with urlopen(url, timeout=90) as response, output.open("wb") as target:
                shutil.copyfileobj(response, target)
            break
        except OSError:
            if attempt == 2:
                raise
            time.sleep(5)
    if digest(output.read_bytes()).hexdigest() != expected:
        raise RuntimeError(f"Hash inválido en {output.name}")


def run(*cmd, expect=0):
    print("Ejecutando", *cmd, flush=True)
    result = subprocess.run(cmd, timeout=180, cwd=ROOT)
    if result.returncode != expect:
        raise RuntimeError(f"Se esperaba {expect} y se obtuvo {result.returncode}")


def test_source(arch, work):
    bits, checksum = EDITORS[arch]
    archive = work / f"Godot_v4.7.2-stable_win{bits}.exe.zip"
    download("https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/"
             + archive.name, archive, sha512, checksum)
    with ZipFile(archive) as files:
        files.extractall(work)
    editor = next(work.rglob("*_console.exe"))
    base = [editor, "--headless", "--path", ROOT / "MARTIN-EXPRES"]
    run(*base, "--import")
    for suite in ("rails", "saving", "intro", "animation", "check"):
        run(*base, "-s", f"res://tests/{suite}.gd")


@contextmanager
def locked(path):
    import _winapi
    handle = _winapi.CreateFile(str(path), 0x80000000, 0, 0, 3, 0x80, 0)
    try:
        yield
    finally:
        _winapi.CloseHandle(handle)


def snapshot(paths):
    return {p: sha256(p.read_bytes()).digest() for p in paths}


def test_installer(arch, work):
    sys.path.insert(0, str(ROOT / "package"))
    from packaging import check_pe
    from edition import validate_pack
    app = Path(os.environ["LOCALAPPDATA"]) / "Programs" / "MartinExpres"
    saves = Path(os.environ["APPDATA"]) / "Godot/app_userdata/MARTIN EXPRES"
    if app.exists() or (saves / "mis_maquetas.json").exists():
        raise RuntimeError("La prueba requiere un perfil de Windows sin instalaciones previas.")
    installer = work / f"MARTIN-EXPRES-Instalador-{arch}.exe"
    download(f"https://raw.githubusercontent.com/superuserrrr/martinexpres/{DOWNLOADS}/{installer.name}",
             installer, sha256, INSTALLERS[arch])
    exe, pack, remove = (app / name for name in ("MARTIN EXPRES.exe", "MARTIN EXPRES.pck", "Desinstalar.exe"))
    check_pe(installer, arch, False)
    if arch == "x64":
        previous = work / "instalador-0.5.2.exe"
        download("https://raw.githubusercontent.com/superuserrrr/martinexpres/"
                 "fe33f0c7d7c0e81e901738b1074a80ce47a663ff/MARTIN-EXPRES-Instalador.exe",
                 previous, sha256, "0cf71ef4279ba7fb9ca875ad2319d71c6d196f802a7e3c3ea1226c4a776bd2bc")
        run(previous, "/S")
        run(exe, "--headless", "--audio-driver", "Dummy", "--quit-after", "15")
        saves.mkdir(exist_ok=True, parents=True)
        marker = saves / "anterior.txt"
        marker.write_text("0.5.2", encoding="ascii")
        original = snapshot((exe, pack, app / "LEEME.txt", remove, marker, *saves.glob("mis_maquetas.json*")))
        # A sharing error after replacing the first two files must restore both.
        with locked(app / "LEEME.txt"):
            run(installer, "/S", expect=4)
        if snapshot(original) != original:
            raise RuntimeError("Falló la recuperación de la versión anterior.")
        print("Recuperada la versión 0.5.2 tras una actualización interrumpida")
    run(installer, "/S")
    if arch == "x64":
        preserved = {f: h for f, h in original.items() if f.parent == saves}
        if snapshot(preserved) != preserved or snapshot([exe])[exe] == original[exe]:
            raise RuntimeError("Falló la actualización desde 0.5.2.")
        print("Actualización desde 0.5.2 correcta")
    for target in (exe, remove):
        check_pe(target, arch, False)
    validate_pack(pack.read_bytes(), False, "")
    with subprocess.Popen([exe, "--headless", "--audio-driver", "Dummy", "--quit-after", "320"]) as game:
        time.sleep(0.65)
        run(installer, "/S", expect=2)
        if game.poll() is not None or game.wait(timeout=45) != 0:
            raise RuntimeError("El juego se cerró durante la prueba del instalador.")
    print("Actualización bloqueada con el juego abierto")
    saves.mkdir(exist_ok=True, parents=True)
    marker = saves / "prueba de actualización ñ.txt"
    marker.write_text("test", encoding="utf-8")
    before = snapshot((exe, pack, remove, marker, *saves.glob("mis_maquetas.json*")))
    # The executable is already closed. An exclusive external reader must also stop the update.
    with locked(pack):
        run(installer, "/S", expect=2)
    if snapshot(before) != before:
        raise RuntimeError("La actualización bloqueada modificó archivos.")
    run(installer, "/S")
    if snapshot(before) != before:
        raise RuntimeError("La reinstalación alteró los datos.")
    run(remove, "/S")
    # NSIS may delegate uninstall to a copy in the temporary directory.
    for _ in range(120):
        if not any(p.exists() for p in (exe, pack, remove)):
            break
        time.sleep(0.25)
    else:
        raise RuntimeError("Desinstalación incompleta.")
    if any(sha256(p.read_bytes()).digest() != h for p, h in before.items() if p.parent == saves):
        raise RuntimeError("Se perdieron datos al desinstalar.")
    print("Instalación, bloqueo, actualización y desinstalación correctos", arch)


if __name__ == "__main__":
    if sys.platform != "win32" or os.getenv("GITHUB_ACTIONS") != "true" or os.getenv("RUNNER_ENVIRONMENT") != "github-hosted":
        sys.exit("Solo para máquinas temporales de GitHub Actions.")
    parser = argparse.ArgumentParser()
    parser.add_argument("arch", choices=EDITORS)
    arch = parser.parse_args().arch
    with tempfile.TemporaryDirectory(prefix="prueba ñ ") as tmp:
        test_source(arch, Path(tmp))
        test_installer(arch, Path(tmp))
