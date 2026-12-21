"""Package the stable 0.5.0 runtime and Vapor del mundo in one installer."""
from hashlib import sha256
from pathlib import Path
from zipfile import ZipFile
import argparse
import os
import shutil
import sys
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
NAME = "MARTIN EXPRES"
PACK = NAME + ".pck"
EXE = NAME + ".exe"
INSTALLER = "MARTIN-EXPRES-0.5.0-Vapor-Instalador-x64.exe"
# Public release v0.5.0, commit 034b239.
BASE_HASH = "acf675af5c4d5ce0f2df667779a3a0f166b66853ea17ef6608b36553588945d3"
EXE_HASH = "591ada9cc28d3286c0e54921fb54511a52e6d402956157004dc56b65518667ee"
GENERIC_VOICE = "0ca752a33a6f10bd172f127d8e8eea487ea4de33d9a9bc927193928b34b92024"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def validate_source(project, private):
    settings = (project / "project.godot").read_text(encoding="utf-8")
    require('config/version="0.5.0"' in settings, "La versión base debe ser la 0.5.0")
    song = (project / "audio/portada.mp3").is_file()
    if private:
        require(song and "pink_name=" in settings, "Faltan recursos de la edición familiar")
    else:
        require(not song and "pink_name" not in settings
                and not (project / "audio/portada.mp3.import").exists()
                and digest(project / "audio/rosa.wav") == GENERIC_VOICE,
                "No se admiten recursos familiares en la publicación")


def validate_pack(raw, private=False):
    require(raw.startswith(b"GDPC"), "Formato de paquete incorrecto")
    for item in (b"0.5.0", b"mundo.png", b"freno.wav", b"horn7.wav", b"vagones.wav", b"game.gd"):
        require(item in raw, "Falta un recurso de la ampliación")
    for item in (b"trains/pink_name", b"portada.mp3"):
        require((item in raw) == private, "La edición del paquete es incorrecta")
    require(b"tests/world.gd" not in raw, "Las pruebas deben quedar fuera de la descarga")


def build_installer(pack, output, base_zip, private=False, signed=False):
    """Reuse the verified v0.5.0 runtime, with optional Authenticode signing."""
    raw = pack.read_bytes()
    validate_pack(raw, private)
    require(digest(base_zip) == BASE_HASH, "Se necesita el ZIP público original de la 0.5.0")
    output = output.resolve()
    require(not output.exists(), "Especifica un directorio de salida nuevo")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        stage = Path(tmp)
        portable = stage / "Portable"
        portable.mkdir()
        engine = portable / EXE
        with ZipFile(base_zip) as archive:
            engine.write_bytes(archive.read(NAME + "/" + EXE))
            require(digest(engine) == EXE_HASH, "Ejecutable de base distinto")
            (portable / "licenses").mkdir()
            for item in ("Fredoka-LICENSE", "NSIS", "VOICE-LICENSE", "godot-COPYRIGHT", "godot-LICENSE"):
                name = "licenses/" + item + ".txt"
                (portable / name).write_bytes(archive.read(NAME + "/" + name))
        (portable / PACK).write_bytes(raw)
        shutil.copyfile(ROOT / "package/LEEME.txt", portable / "LEEME.txt")
        define = "/D" if os.name == "nt" else "-D"
        nsis = [os.getenv("MAKENSIS", "makensis"), define + "BUILD_DIR=" + str(stage)]
        if signed:
            # Work on a copy. Fail closed if any of the three signatures fails.
            subprocess.run([sys.executable, ROOT / "package/sign_windows.py", engine], check=True)
            nsis.extend([define + "PYTHON_EXE=" + sys.executable, define + "SIGN_RELEASE"])
        subprocess.run([*nsis, ROOT / "package/installer.nsi"], cwd=ROOT, timeout=600, check=True)
        setup = stage / INSTALLER
        require(setup.stat().st_size > 30_000_000, "Instalador incompleto")
        if not signed:
            require(digest(engine) == EXE_HASH, "Se ha modificado el ejecutable")
        result = stage / "result"
        result.mkdir()
        checksum = f"{digest(setup)}  {setup.name}\n"
        (result / "SHA256SUMS.txt").write_bytes(checksum.encode("ascii"))
        setup.rename(result / setup.name)
        result.rename(output)
        print(checksum, end="")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--base", type=Path, required=True, help="ZIP portátil original de v0.5.0")
    parser.add_argument("--private", action="store_true", help="Solo para una copia local personalizada")
    parser.add_argument("--signed", action="store_true", help="Firma de confianza en Windows")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    project = ROOT / "MARTIN-EXPRES"
    validate_source(project, args.private)
    output = args.output.resolve()
    require(not output.exists(), "Especifica un directorio de salida nuevo")
    output.parent.mkdir(parents=True, exist_ok=True)
    godot = [os.getenv("GODOT", "godot"), "--headless", "--path", str(project)]
    subprocess.run([*godot, "--import"], check=True, timeout=180)
    for suite in ("rails", "saving", "intro", "check", "world"):
        subprocess.run([*godot, "-s", f"res://tests/{suite}.gd"], check=True, timeout=180)
    with tempfile.TemporaryDirectory(dir=output.parent) as tmp:
        pack = Path(tmp) / PACK
        subprocess.run([*godot, "--export-pack", "Windows Desktop", pack], check=True, timeout=180)
        build_installer(pack, output, args.base, args.private, args.signed)


if __name__ == "__main__":
    main()
