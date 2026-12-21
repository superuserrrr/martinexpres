"""Build verified Windows releases without clearing any earlier download."""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from zipfile import ZipFile, ZIP_DEFLATED

from edition import validate_source
from packaging import PROJECT, HERE, check_pe, windows_package
from sign_windows import configuration

PRESETS = {"x64": "Windows Desktop", "x86": "Windows x86"}


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def nsis_command(build, arch, private, signed):
    nsis = shutil.which(os.getenv("MAKENSIS") or "makensis")
    if not nsis:
        raise ValueError("Falta NSIS 3.11 con los destinos x86 y amd64.")
    flag = "/" if os.name == "nt" else "-"
    options = [f"DBUILD_DIR={build.resolve()}", f"DPYTHON_EXE={sys.executable}"]
    if arch == "x86":
        options.append("DWINDOWS_X86")
    if private:
        options.append("DPRIVATE_EDITION")
    if signed:
        options.append("DSIGN_RELEASE")
    return [nsis, *(flag + o for o in options), str(HERE / "installer.nsi")]


def package(build, arch, private, signed):
    portable = build / "Portable"
    (portable / "licenses").mkdir(parents=True)
    for f in (PROJECT / "licenses").glob("*.txt"):
        shutil.copyfile(f, portable / "licenses" / f.name)
    shutil.copyfile(HERE / "LEEME.txt", portable / "LEEME.txt")
    exe = portable / "MARTIN EXPRES.exe"
    godot("--export-release", PRESETS[arch], str(exe))
    windows_package(build, arch, private, signed)
    # NSIS is the sole owner of all three signing steps, including the game.
    subprocess.run(nsis_command(build, arch, private, signed), cwd=HERE.parent, check=True)
    installer = build / f"MARTIN-EXPRES-Instalador-{arch}.exe"
    for target in (exe, installer):
        check_pe(target, arch, signed)
    archive = build / f"MARTIN-EXPRES-Portable-{arch}.zip"
    with ZipFile(archive, "w", ZIP_DEFLATED, compresslevel=5) as z:
        for f in sorted(portable.rglob("*")):
            if f.is_file():
                if f.suffix.lower() not in (".exe", ".txt", ".pck") or (f.suffix.lower()==".exe" and f!=exe):
                    raise ValueError("Archivo no previsto en el ZIP: " + f.name)
                z.write(f, "MARTIN EXPRES/" + f.relative_to(portable).as_posix())
    with ZipFile(archive) as z:
        for name in z.namelist():
            if z.read(name) != (portable / name.split("/",1)[1]).read_bytes():
                raise ValueError("El ZIP no coincide con los archivos comprobados.")
    return [installer, archive]


def godot(*args):
    subprocess.run([os.environ.get("GODOT","godot"), "--headless", "--path", str(PROJECT),
                    *args], check=True, timeout=300)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--arch", choices=(*PRESETS,"both"), default="both")
    parser.add_argument("--private", action="store_true")
    parser.add_argument("--signed", action="store_true")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    validate_source(PROJECT, args.private)
    if args.signed:
        configuration()
    output = (args.output or HERE.parent / "builds" / ("family" if args.private else "public")).resolve()
    if output.exists():
        raise ValueError("La carpeta de salida ya existe. Usa --output con una ruta nueva.")
    output.parent.mkdir(exist_ok=True, parents=True)
    godot("--import")
    for suite in ("rails","saving","intro","animation","check","world"):
        godot("-s", f"res://tests/{suite}.gd")
    with tempfile.TemporaryDirectory(dir=output.parent) as temp:
        stage = Path(temp)
        result = stage / "release"
        result.mkdir()
        for arch in PRESETS if args.arch=="both" else (args.arch,):
            with tempfile.TemporaryDirectory(dir=stage) as workspace:
                for file in package(Path(workspace), arch, args.private, args.signed):
                    file.replace(result / file.name)
        sums = "".join(f"{digest(p)}  {p.name}\n" for p in sorted(result.iterdir()))
        (result / "SHA256SUMS.txt").write_text(sums, encoding="ascii", newline="\n")
        result.rename(output)
    print("Archivos verificados en", output)
    print(sums)


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError, subprocess.SubprocessError) as exc:
        sys.exit(str(exc))
