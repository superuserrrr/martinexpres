"""Check the edition and Windows artifacts before optional signing."""
import argparse
import array
from pathlib import Path
import re
import struct
import sys
from edition import validate_source, validate_pack

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent / "MARTIN-EXPRES"
ARCHES = {"x64": (0x8664, 0x20B, 112), "x86": (0x014C, 0x10B, 96)}


def verify_inputs(build, arch, private):
    name = validate_source(PROJECT, private)
    config = (PROJECT / "project.godot").read_text(encoding="utf-8")
    version = re.search(r'^config/version="(\d+\.\d+\.\d+)"$', config, re.M)[1]
    presets = (PROJECT / "export_presets.cfg").read_text(encoding="utf-8")
    nsis = (HERE / "installer.nsi").read_text(encoding="utf-8")
    info = (build / "Portable/LEEME.txt").read_text(encoding="utf-8")
    if not (all(presets.count(f'application/{key}_version="{version}.0"') == 2 for key in ("file","product"))
            and f'!define VERSION "{version}"' in nsis
            and 'VIProductVersion "${VERSION}.${BUILD}"' in nsis
            and 'VIAddVersionKey "FileVersion" "${VERSION}.${BUILD}"' in nsis
            and '"DisplayVersion" "${VERSION}"' in nsis
            and info.splitlines()[0].endswith("·  " + version)):
        raise ValueError(f"Godot, NSIS y LEEME deben coincidir con la versión {version}.")
    if not (HERE / "Panot.ico").read_bytes().startswith(b"\0\0\1\0"):
        raise ValueError("El icono del instalador no es válido.")
    if not private and ("La melodía original de esta edición" in info or "está el TREN ESPECIAL" in info):
        raise ValueError("El manual no corresponde a la edición pública.")
    validate_pack((build / "Portable/MARTIN EXPRES.pck").read_bytes(), private, name)
    check_pe(build / "Portable/MARTIN EXPRES.exe", arch, False)


def checksum(file, length):
    words = array.array('H')
    words.fromfile(file, length // 2)
    if sys.byteorder != "little":
        words.byteswap()
    value = sum(words) + (file.read(1)[0] if length % 2 else 0)
    while value >> 16:
        value = (value & 65535) + (value >> 16)
    return value + length


def check_pe(path, arch, signed):
    machine, magic, directories = ARCHES[arch]
    with path.open("rb") as f:
        if f.read(2) != b'MZ':
            raise ValueError(f"{path.name} no es un ejecutable.")
        f.seek(60)
        pe = struct.unpack('<I', f.read(4))[0]
        f.seek(pe)
        if f.read(6) != b"PE\0\0" + struct.pack("<H", machine):
            raise ValueError(f"Se esperaba {arch} en {path.name}.")
        f.seek(pe + 24)
        if f.read(2) != struct.pack("<H", magic):
            raise ValueError("Cabecera PE incompatible.")
        f.seek(pe + 24 + directories + 8 * 4)
        start, size = struct.unpack("<II", f.read(8))
        if (signed and not (start and size and start + size <= path.stat().st_size)) or (not signed and (start or size)):
            raise ValueError("Estado inesperado de la firma digital.")
    return pe + 24 + 64


def windows_package(build, arch, private=False, signed=False, verify_only=False):
    verify_inputs(build, arch, private)
    if signed or verify_only:
        return
    exe = build / "Portable/MARTIN EXPRES.exe"
    offset = check_pe(exe, arch, False)
    with exe.open("r+b") as f:
        f.seek(offset)
        f.write(bytes(4))
        f.seek(0)
        value = checksum(f, exe.stat().st_size)
        f.seek(offset)
        f.write(struct.pack("<I", value))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--build", type=Path, default=HERE.parent/"builds")
    parser.add_argument("--arch", choices=ARCHES, default="x64")
    parser.add_argument("--private", action="store_true")
    parser.add_argument("--signed", action="store_true")
    parser.add_argument("--verify-only", action="store_true")
    args = parser.parse_args()
    windows_package(args.build, args.arch, args.private, args.signed, args.verify_only)
