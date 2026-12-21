"""Validate the installer inputs and refresh the unsigned Windows PE checksum."""
import struct
from pathlib import Path
import array
import re
import sys

def verify_inputs():
    project = Path("MARTIN-EXPRES")
    config = (project / "project.godot").read_text(encoding="utf-8")
    version = re.search(r'^config/version="(\d+\.\d+\.\d+)"$', config, re.M)[1]
    export = (project / "export_presets.cfg").read_text(encoding="utf-8")
    nsis = Path("package/installer.nsi").read_text(encoding="utf-8")
    info = Path("builds/Portable/LEEME.txt").read_text(encoding="utf-8")
    if not (all(f'application/{key}_version="{version}.0"' in export for key in ("file","product"))
            and f'VIProductVersion "{version}.0"' in nsis
            and f'VIAddVersionKey "FileVersion" "{version}"' in nsis
            and f'"DisplayVersion" "{version}"' in nsis
            and info.splitlines()[0].endswith("·  " + version)):
        raise ValueError(f"Las versiones de Godot, NSIS y LEEME deben coincidir con {version}")
    if not Path("package/Panot.ico").read_bytes().startswith(b"\0\0\1\0"):
        raise ValueError("El icono del instalador no es válido")
    if not Path("builds/Portable/MARTIN EXPRES.pck").stat().st_size:
        raise ValueError("Falta el paquete del juego")

def checksum(file, length):
    # Treat a final odd byte as the low half of a zero-padded word.
    words = array.array('H')
    words.fromfile(file, length // 2)
    if sys.byteorder != "little":
        words.byteswap()
    value = sum(words) + (file.read(1)[0] if length % 2 else 0)
    while value >> 16:
        value = (value & 65535) + (value >> 16)
    return value + length

def windows_package():
    verify_inputs()
    exe = Path("builds/Portable/MARTIN EXPRES.exe")
    with exe.open("r+b") as f:
        assert f.read(2)==b'MZ'
        f.seek(60)
        pe=struct.unpack('<I', f.read(4))[0]
        f.seek(pe)
        assert f.read(6)==b'PE\x00\x00\x64\x86'
        f.seek(pe+24+112+8*4)
        assert f.read(8)==bytes(8), "This build already has a signature"
        checksum_at=pe+24+64
        f.seek(checksum_at)
        f.write(bytes(4))
        f.seek(0)
        value = checksum(f, exe.stat().st_size)
        f.seek(checksum_at)
        f.write(struct.pack('<I',value))
if __name__=="__main__": windows_package()
