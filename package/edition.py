"""One distribution boundary for Godot desktop and web releases."""
import configparser
import hashlib
import json
from pathlib import Path

# The repository's generic voice line. A new recording requires explicit review.
PUBLIC_VOICE_SHA256 = "0ca752a33a6f10bd172f127d8e8eea487ea4de33d9a9bc927193928b34b92024"


def validate_source(project: Path, private: bool) -> str:
    settings = configparser.ConfigParser(interpolation=None, strict=True)
    settings.read_string("[root]\n" + (project / "project.godot").read_text(encoding="utf-8-sig"))
    custom_name = json.loads(settings.get("trains", "pink_name", fallback='""'))
    song = project / "audio/portada.mp3"
    voice = hashlib.sha256((project / "audio/rosa.wav").read_bytes()).hexdigest()
    if private:
        if not (custom_name.strip() and song.is_file() and song.stat().st_size):
            raise ValueError("Falta la música o el nombre del tren de la edición familiar.")
    elif custom_name or song.exists() or song.with_suffix(".mp3.import").exists() or voice != PUBLIC_VOICE_SHA256:
        raise ValueError("Se han detectado recursos privados. No se generará la edición pública.")
    return custom_name


def validate_pack(data: bytes, private: bool, custom_name: str):
    if not data.startswith(b"GDPC"):
        raise ValueError("El archivo PCK no es válido.")
    if (b"portada.mp3" in data) != private or (b"trains/pink_name" in data) != private:
        raise ValueError("El contenido del PCK no corresponde a la edición seleccionada.")
    if private and (not custom_name or custom_name.encode() not in data):
        raise ValueError("El nombre del tren y la edición exportada no coinciden.")
