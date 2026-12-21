"""Run with python -m unittest discover -s package/tests. No network or signing keys."""
import io
import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch, call

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import edition
import packaging as win
import sign_windows as signer


class PackageTests(unittest.TestCase):
    def setUp(self):
        work = tempfile.TemporaryDirectory(prefix="pruebas de publicación ñ ")
        self.addCleanup(work.cleanup)
        self.root = Path(work.name)
        (self.root / "audio").mkdir()
        (self.root / "audio/rosa.wav").write_bytes(b"generic")
        self.config = self.root / "project.godot"
        self.config.write_text("config_version=5\n[application]\n", encoding="utf-8")
        voice = edition.hashlib.sha256(b"generic").hexdigest()
        mock = patch.object(edition, "PUBLIC_VOICE_SHA256", voice)
        mock.start()
        self.addCleanup(mock.stop)

    def test_public_rejects_private_resources_individually(self):
        self.assertEqual(edition.validate_source(self.root, False), "")
        for name in ("portada.mp3", "portada.mp3.import", "rosa.wav"):
            with self.subTest(name=name):
                f = self.root / "audio" / name
                f.write_bytes(b"custom")
                with self.assertRaises(ValueError):
                    edition.validate_source(self.root, False)
                f.unlink()
        (self.root / "audio/rosa.wav").write_bytes(b"generic")
        self.config.write_text('[trains]\npink_name = "Prueba"\n', encoding="utf-8")
        for private in (True, False):
            with self.assertRaises(ValueError):
                edition.validate_source(self.root, private)
        (self.root / "audio/portada.mp3").write_bytes(b"sample")
        self.assertEqual(edition.validate_source(self.root, True), "Prueba")

    def test_exported_pack_matches_selected_edition(self):
        generic = b"GDPC...audio/jingle.wav"
        song = b"res://audio/portada.mp3.import"
        train = b"trains/pink_name...Prueba"
        edition.validate_pack(generic, False, "")
        edition.validate_pack(generic + train + song, True, "Prueba")
        for payload in (b"bad", generic + song, generic + train):
            for private in (False, True):
                with self.assertRaises(ValueError):
                    edition.validate_pack(payload, private, "Prueba")
        with self.assertRaises(ValueError):
            edition.validate_pack(generic + song + train, False, "")
        with self.assertRaises(ValueError):
            edition.validate_pack(generic + song + train, True, "Otro")

    def test_signed_build_only_validates_sources(self):
        with patch.object(win, "verify_inputs") as validate:
            win.windows_package(self.root, "x86", signed=True)
            validate.assert_called_once_with(self.root, "x86", False)
        self.assertEqual(win.checksum(io.BytesIO(b"\xff\xff\x01"), 3), 4)

    def test_pe32_and_pe32_plus(self):
        path = self.root / "test.exe"
        for arch, machine, magic, directories in [
                ("x86", 0x14c, 0x10b, 96), ("x64", 0x8664, 0x20b, 112)]:
            data = bytearray(512)
            data[:2] = b"MZ"
            struct.pack_into("<I", data, 60, 128)
            struct.pack_into("<4sH", data, 128, b"PE\0\0", machine)
            struct.pack_into("<H", data, 152, magic)
            path.write_bytes(data)
            self.assertEqual(win.check_pe(path, arch, False), 216)
            with self.assertRaises(ValueError):
                win.check_pe(path, "x86" if arch == "x64" else "x64", False)
            with self.assertRaises(ValueError):
                win.check_pe(path, arch, True)
            struct.pack_into("<II", data, 152 + directories + 32, 500, 12)
            path.write_bytes(data)
            win.check_pe(path, arch, True)
            with self.assertRaises(ValueError):
                win.check_pe(path, arch, False)


class SigningTests(unittest.TestCase):
    def setUp(self):
        self.timestamp = "https://timestamp.example.test/ts"
        for change in (patch.dict(os.environ, {"MARTIN_TIMESTAMP_URL": self.timestamp}, clear=True),
                       patch.object(signer.shutil, "which", return_value="signtool")):
            change.start()
            self.addCleanup(change.stop)

    def check_calls(self, options):
        target = str(Path(__file__).resolve())
        with patch.object(signer.subprocess, "run") as run:
            signer.sign(Path(target))
            self.assertEqual(run.call_args_list, [
                call(["signtool", "sign", "/fd", "SHA256", "/tr", self.timestamp,
                      "/td", "SHA256", *options, target], check=True),
                call(["signtool", "verify", "/pa", "/all", "/tw", target], check=True)])

    def test_cert_and_verify_failure(self):
        os.environ["MARTIN_CERT_SHA1"] = "ab " * 20
        self.check_calls(["/sha1", "ab" * 20])
        with patch.object(signer.subprocess, "run", side_effect=[None, subprocess.CalledProcessError(1, "verify")]):
            with self.assertRaises(subprocess.CalledProcessError):
                signer.sign(Path(__file__))

    def test_artifact_signing(self):
        with tempfile.TemporaryDirectory(prefix="firma de prueba ") as tmp:
            lib = Path(tmp) / "Azure.CodeSigning.Dlib.dll"
            meta = Path(tmp) / "profile.json"
            os.environ.update(MARTIN_SIGN_DLIB=str(lib), MARTIN_SIGN_METADATA=str(meta))
            with self.assertRaises(ValueError):
                signer.configuration()
            lib.touch()
            meta.write_text("{}", encoding="utf-8")
            with self.assertRaises(ValueError):
                signer.configuration()
            meta.write_text(json.dumps({"Endpoint":"https://example.test", "CodeSigningAccountName":"test",
                                        "CertificateProfileName":"test"}), encoding="utf-8-sig")
            self.check_calls(["/dlib", str(lib), "/dmdf", str(meta)])
            os.environ["MARTIN_CERT_SHA1"] = "a" * 40
            with self.assertRaises(ValueError):
                signer.configuration()

    def test_refuse_missing_certificate_timestamp_or_sdk(self):
        with self.assertRaises(ValueError):
            signer.configuration()
        os.environ["MARTIN_CERT_SHA1"] = "f" * 40
        with patch.object(signer.shutil, "which", return_value=None):
            with self.assertRaisesRegex(ValueError, "SDK"):
                signer.configuration()
        for url in ("", "file:///local", "https://name:pw@example.test"):
            os.environ["MARTIN_TIMESTAMP_URL"] = url
            with self.assertRaises(ValueError):
                signer.configuration()
