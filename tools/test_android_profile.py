import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest
import zipfile

import android_profile as profile


class LocalDevice:
    package = "org.bharatdrive.development.v50"

    def __init__(self, root):
        self.root = root
        self.env = dict(os.environ)
        (root / "files").mkdir()

    def run(self, script, payload=None):
        output = subprocess.run(
            ["sh", "-c", script], cwd=self.root, env=self.env,
            input=payload, capture_output=True, check=False,
        )
        if output.returncode:
            raise RuntimeError(output.stderr.decode() or f"status {output.returncode}")
        return output.stdout

    def ensure_stopped(self):
        pass


class AndroidProfileTest(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.device = LocalDevice(self.root)
        self.files = self.root / "files"

    def test_migrate_three_sections_and_keep_an_independent_profile(self):
        records = {
            "career_v3.json": b'{"odometer":17.0,"completed":[4,6]}',
            "atlas_controls.cfg": b"[controls]\n\nsizes=Vector3i(1, 0, 2)\n",
            "real_ncr_profile.cfg": b"[drive]\nmodel=7\n\n[jobs]\ncompleted=[1, 1]\n",
        }
        archive = self.root / "old-package.zip"
        (self.files / "sandbox_v4.json").write_bytes(b'{"cash":0}')
        (self.files / "atlas_drive_v5.json.pending").write_bytes(b"{")
        profile.write_archive(archive, "org.bharatdrive.development.v45", records)
        self.assertEqual(archive.stat().st_mode & 0o777, 0o600)
        profile.restore(self.device, profile.read_archive(archive))
        existing = profile.snapshot(self.device)
        self.assertEqual(existing, {**records, "sandbox_v4.json": b'{"cash":0}'})
        self.assertFalse(list(self.files.glob(".bharat-transfer.*")))

    def test_rollback_when_a_second_file_cannot_be_committed(self):
        previous = b'{"cash":2100}'
        (self.files / "career_v3.json").write_bytes(previous)
        bin_dir = self.root / "bin"
        bin_dir.mkdir()
        command = bin_dir / "mv"
        real_mv = shutil.which("mv") or "/bin/mv"
        command.write_text(
            "#!/bin/sh\n"
            'case "$2" in files/.bharat-transfer.*/sandbox_v4.json) exit 19;; esac\n'
            f'exec {real_mv} "$@"\n'
        )
        command.chmod(0o700)
        self.device.env["PATH"] = str(bin_dir) + ":" + self.device.env["PATH"]
        with self.assertRaises(RuntimeError):
            profile.restore(self.device, {
                "career_v3.json": b'{"cash":7000}',
                "sandbox_v4.json": b'{"cash":1}',
            })
        self.assertEqual(profile.snapshot(self.device), {"career_v3.json": previous})
        self.assertFalse(list(self.files.glob(".bharat-transfer.*")))

    def test_reject_unknown_members_before_any_restore(self):
        path = self.root / "rejected.zip"
        with zipfile.ZipFile(path, "w") as archive:
            manifest = {"format": 1, "source_package": self.device.package, "files": ["../outside"]}
            archive.writestr(profile.MANIFEST, json.dumps(manifest))
            archive.writestr("../outside", "ignored")
        with self.assertRaises(ValueError):
            profile.read_archive(path)
        self.assertEqual(list(self.files.iterdir()), [])

    def test_backup_never_replaces_an_existing_archive(self):
        path = self.root / "previous.zip"
        profile.write_archive(path, self.device.package, {})
        old = path.read_bytes()
        with self.assertRaises(FileExistsError):
            profile.write_archive(path, self.device.package, {"career_v3.json": b"{}"})
        self.assertEqual(old, path.read_bytes())
