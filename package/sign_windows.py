"""Sign one release component with a certificate already in the Windows user store."""
import os
from pathlib import Path
import re
import subprocess
import sys
from urllib.parse import urlparse


def sign(path: Path):
    fingerprint = os.environ.get("MARTIN_CERT_SHA1", "").replace(" ", "")
    timestamp = os.environ.get("MARTIN_TIMESTAMP_URL", "")
    if not re.fullmatch(r"[a-fA-F0-9]{40}", fingerprint):
        raise ValueError("Falta la huella del certificado de firma en MARTIN_CERT_SHA1")
    url = urlparse(timestamp)
    if url.scheme not in ("https", "http") or not url.hostname or url.username:
        raise ValueError("Falta el servicio de sellado de tiempo RFC 3161 en MARTIN_TIMESTAMP_URL")
    target = str(path.resolve(strict=True))
    # /sha1 selects the certificate by thumbprint. Both digests use SHA-256.
    subprocess.run(["signtool.exe", "sign", "/sha1", fingerprint, "/fd", "SHA256",
                    "/tr", timestamp, "/td", "SHA256", target], check=True)
    subprocess.run(["signtool.exe", "verify", "/pa", "/all", "/tw", target], check=True)


if __name__ == "__main__":
    sign(Path(sys.argv[1]))
