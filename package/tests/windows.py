"""Exercise the public installer on a fresh, disposable GitHub Windows runner."""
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
sys.path.insert(0, str(ROOT / "package"))
from packaging import EXE_HASH, EXE, PACK, INSTALLER, digest, validate_pack

BASE = "https://raw.githubusercontent.com/superuserrrr/martinexpres/"
PREVIOUS = "942827d02b67f8da08671f0b1bfc9695896668d5/MARTIN-EXPRES-Instalador.exe"
SETUP = "a6e6cbaee5721f133c8d12b1663faf9c410ab707/v0.5.0-vapor/" + INSTALLER
SETUP_HASH = "876a978dc2585741e90d6b8290019ce231e2d5bfffc7cb7f931db62eb4ca5163"
PACK_HASH = "a7019abbf1eb77ff4b7b99b5cb3923160d45699f7d69921e0464803e0110ced5"
OLD_HASH = "5377276379796207fe07485af4cc5b69e3c13c8934ea31a69c19397f4365aefa"
EDITORS = {
    "x64": ("64", "83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993"),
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
    for suite in ("rails", "saving", "intro", "check", "world"):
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


def test_installer(work):
    import winreg
    app = Path(os.environ["LOCALAPPDATA"]) / "Programs" / "MartinExpres"
    saves = Path(os.environ["APPDATA"]) / "Godot/app_userdata/MARTIN EXPRES"
    if app.exists() or any(saves.glob("mis_maquetas*.json*")):
        raise RuntimeError("La prueba requiere un perfil de Windows sin instalaciones previas.")
    installer = work / INSTALLER
    previous = work / "instalador-0.5.0.exe"
    download(BASE + PREVIOUS, previous, sha256, OLD_HASH)
    download(BASE + SETUP, installer, sha256, SETUP_HASH)
    exe, pack, remove = (app / name for name in (EXE, PACK, "Desinstalar.exe"))
    desktop = Path(os.environ["USERPROFILE"]) / "Desktop/MARTIN EXPRES.lnk"
    start = Path(os.environ["APPDATA"]) / "Microsoft/Windows/Start Menu/Programs/MARTIN EXPRES.lnk"
    key = r"Software\Microsoft\Windows\CurrentVersion\Uninstall\MartinExpres"
    def verify():
        if digest(exe) != EXE_HASH or digest(pack) != PACK_HASH:
            raise RuntimeError("No coincide el motor original o el paquete de juego.")
        validate_pack(pack.read_bytes())
        if not (desktop.is_file() and start.is_file() and remove.is_file()):
            raise RuntimeError("Falta un acceso directo o el desinstalador.")
        with winreg.OpenKey(winreg.HKEY_CURRENT_USER, key, 0,
                            winreg.KEY_READ | winreg.KEY_WOW64_32KEY) as reg:
            if winreg.QueryValueEx(reg, "DisplayVersion")[0] != "0.5.0.1":
                raise RuntimeError("Versión registrada incorrecta.")
        print("Motor original, datos, versión y accesos directos verificados")
    run(previous, "/S")
    run(exe, "--headless", "--audio-driver", "Dummy", "--quit-after", "15")
    saves.mkdir(exist_ok=True, parents=True)
    # A previous installation can have user data even if the old title screen never saved.
    legacy = saves / "mis_maquetas.json"
    if not legacy.exists():
        table = '{"start":[1,1,0],"cells":[[1,1,0,0,0]],"stops":[]}'
        legacy.write_text('{"version":4,"train":1,"layouts":[' + ",".join([table]*3) + ']}', encoding="utf-8")
    marker = saves / "anterior.txt"
    marker.write_text("0.5.0", encoding="ascii")
    original = snapshot((exe, pack, app / "LEEME.txt", remove, marker, *saves.glob("mis_maquetas*.json*")))
    # A sharing error after replacing the first two files must restore both.
    with locked(app / "LEEME.txt"):
        run(installer, "/S", expect=4)
    if snapshot(original) != original:
        raise RuntimeError("Falló la recuperación de la versión anterior.")
    print("Recuperada la versión 0.5.0 tras una actualización interrumpida")
    run(installer, "/S")
    preserved = {f: h for f, h in original.items() if f.parent == saves}
    if snapshot(preserved) != preserved or snapshot([exe])[exe] != original[exe] or snapshot([pack])[pack] == original[pack]:
        raise RuntimeError("Falló la actualización desde 0.5.0.")
    print("Actualización desde 0.5.0 correcta")
    verify()
    run(exe, "--headless", "--audio-driver", "Dummy", "--quit-after", "25")
    with subprocess.Popen([exe, "--headless", "--audio-driver", "Dummy", "--quit-after", "320"]) as game:
        time.sleep(0.65)
        run(installer, "/S", expect=2)
        if game.poll() is not None or game.wait(timeout=45) != 0:
            raise RuntimeError("El juego se cerró durante la prueba del instalador.")
    if snapshot(preserved) != preserved:
        raise RuntimeError("El arranque modificó los datos de la versión anterior")
    print("Actualización bloqueada con el juego abierto")
    saves.mkdir(exist_ok=True, parents=True)
    marker = saves / "prueba de actualización ñ.txt"
    marker.write_text("test", encoding="utf-8")
    before = snapshot((exe, pack, remove, marker, *saves.glob("mis_maquetas*.json*")))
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
    if desktop.exists() or start.exists():
        raise RuntimeError("Quedaron accesos directos tras desinstalar.")
    run(installer, "/S")
    verify()
    run(exe, "--headless", "--audio-driver", "Dummy", "--quit-after", "25")
    run(remove, "/S")
    print("Instalación limpia, actualización, bloqueo por uso y desinstalación correctos")


if __name__ == "__main__":
    if sys.platform != "win32" or os.getenv("GITHUB_ACTIONS") != "true" or os.getenv("RUNNER_ENVIRONMENT") != "github-hosted":
        sys.exit("Solo para máquinas temporales de GitHub Actions.")
    with tempfile.TemporaryDirectory(prefix="prueba ñ ") as tmp:
        test_installer(Path(tmp))
        test_source("x64", Path(tmp))
