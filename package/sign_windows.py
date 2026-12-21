"""Authenticode and RFC 3161 signing with a Windows identity or Azure Artifact Signing."""
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
from urllib.parse import urlparse


def configuration():
    thumb = os.getenv("MARTIN_CERT_SHA1", "").replace(" ", "")
    dlib = os.getenv("MARTIN_SIGN_DLIB", "")
    metadata = os.getenv("MARTIN_SIGN_METADATA", "")
    if thumb and (dlib or metadata):
        raise ValueError("Elige un único proveedor de firma.")
    if thumb:
        if not re.fullmatch(r"[a-fA-F0-9]{40}", thumb):
            raise ValueError("MARTIN_CERT_SHA1 debe ser una huella de 40 caracteres hexadecimales.")
        # /sha1 selects the certificate. Both signatures use SHA-256.
        options = ["/sha1", thumb]
    else:
        if not dlib or not metadata:
            raise ValueError("Falta MARTIN_CERT_SHA1 o el par MARTIN_SIGN_DLIB y MARTIN_SIGN_METADATA.")
        files = [Path(p) for p in (dlib, metadata)]
        if not all(p.is_absolute() and p.is_file() for p in files):
            raise ValueError("Usa rutas absolutas existentes al módulo de Azure y a sus metadatos.")
        profile = json.loads(files[1].read_text(encoding="utf-8-sig"))
        if not isinstance(profile, dict) or not all(isinstance(profile.get(key), str) and profile[key].strip()
                for key in ("Endpoint", "CodeSigningAccountName", "CertificateProfileName")):
            raise ValueError("Los metadatos deben indicar el endpoint, la cuenta y el perfil de firma.")
        if urlparse(profile["Endpoint"]).scheme != "https" or not urlparse(profile["Endpoint"]).hostname:
            raise ValueError("El endpoint de Azure debe usar HTTPS.")
        options = ["/dlib", dlib, "/dmdf", metadata]
    timestamp = os.getenv("MARTIN_TIMESTAMP_URL", "")
    url = urlparse(timestamp)
    # Microsoft also documents an HTTP endpoint for its signed timestamp replies.
    if url.scheme not in ("http", "https") or not url.hostname or url.username is not None or url.fragment:
        raise ValueError("Define MARTIN_TIMESTAMP_URL con el servicio RFC 3161 de tu proveedor.")
    tool = shutil.which(os.getenv("MARTIN_SIGNTOOL") or "signtool.exe")
    if not tool:
        raise ValueError("No se encuentra SignTool.exe. Instala el SDK de Windows y añade su carpeta al PATH.")
    return tool, timestamp, options


def sign(path: Path):
    target = str(path.resolve(strict=True))
    tool, timestamp, options = configuration()
    subprocess.run([tool, "sign", "/fd", "SHA256", "/tr", timestamp, "/td", "SHA256",
                    *options, target], check=True)
    subprocess.run([tool, "verify", "/pa", "/all", "/tw", target], check=True)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Uso: python sign_windows.py ARCHIVO")
    try:
        sign(Path(sys.argv[1]))
    except (ValueError, OSError) as exc:
        sys.exit(str(exc))
    except subprocess.CalledProcessError:
        sys.exit("No se pudo firmar o validar el archivo. Se cancela la publicación.")
