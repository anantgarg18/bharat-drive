#!/usr/bin/env python3
"""Transfer a Bharat Drive debug profile between isolated Android packages, offline."""
import argparse
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import zipfile

FILES = {
    "career_v3.json": None,
    "sandbox_v4.json": None,
    "drive_v1.json": None,
    "sandbox_position_v4.json": None,
    "atlas_drive_v5.json": None,
    "real_ncr_profile.cfg": "drive",
    "atlas_controls.cfg": "controls",
}
MAX_BYTES = 1_000_000
PACKAGE = re.compile(r"org\.bharatdrive(?:\.[a-z][a-z0-9]*)+")
MANIFEST = "bharat-drive-profile.json"


def check_package(package):
    if not isinstance(package,str) or not PACKAGE.fullmatch(package):
        raise ValueError("Select a Bharat Drive Android package ID")


def validate(name, payload):
    if name not in FILES or not 0 < len(payload) <= MAX_BYTES:
        raise ValueError(f"Unsupported or empty save file: {name}")
    data = payload.decode("utf-8")
    section = FILES[name]
    if section is None:
        if not isinstance(json.loads(data), dict):
            raise ValueError(f"The save must contain a JSON object: {name}")
    elif not re.search(rf"^\[{section}\]\s*\n+[^\n=]+=\s*\S", data, re.MULTILINE):
        raise ValueError(f"Invalid Godot configuration: {name}")


def write_archive(path, package, records):
    check_package(package)
    for name, data in records.items():
        validate(name, data)
    with os.fdopen(os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "wb") as out:
        with zipfile.ZipFile(out, "w", compression=zipfile.ZIP_DEFLATED) as archive:
            manifest = {"format": 1, "source_package": package, "files": sorted(records)}
            archive.writestr(MANIFEST, json.dumps(manifest))
            for name, data in records.items():
                archive.writestr(name, data)


def read_archive(path):
    with zipfile.ZipFile(path) as archive:
        members = {info.filename: info for info in archive.infolist()}
        if len(members) != len(archive.infolist()) or MANIFEST not in members:
            raise ValueError("Invalid profile manifest")
        for name, info in members.items():
            if name not in {*FILES, MANIFEST} or info.file_size > MAX_BYTES or info.is_dir():
                raise ValueError(f"Unexpected archive member: {name}")
        manifest = json.loads(archive.read(MANIFEST))
        if not isinstance(manifest, dict) or manifest.get("format") != 1:
            raise ValueError("Unsupported profile archive format")
        check_package(manifest.get("source_package", ""))
        records = {name: archive.read(name) for name in members if name != MANIFEST}
        if manifest.get("files") != sorted(records):
            raise ValueError("The archive does not match its manifest")
        for name, data in records.items():
            validate(name, data)
        return records


class Android:
    def __init__(self, adb, serial, package):
        check_package(package)
        self.adb = [adb, "-s", serial] if serial else [adb]
        self.package = package

    def command(self, mode, script, payload=None):
        args = [*self.adb, *mode, script]
        proc = subprocess.run(args, input=payload, capture_output=True, timeout=35)
        if proc.returncode:
            detail = proc.stderr.decode(errors="replace").strip()
            raise RuntimeError(detail or f"ADB command exited with status {proc.returncode}")
        return proc.stdout

    def run(self, script, payload=None):
        mode = ["exec-out"] if payload is None else ["shell", "-T"]
        command = shlex.join(["run-as", self.package, "sh", "-c", script])
        return self.command(mode, command, payload)

    def ensure_stopped(self):
        package = shlex.quote(self.package)
        running = self.command(["shell"], f"if pidof {package} >/dev/null; then echo running; fi")
        if b"running" in running:
            raise RuntimeError("Exit Bharat Drive on the device before copying its profile")


def snapshot(device):
    names = " ".join(FILES)
    found = device.run(f'for name in {names}; do if [ -f "files/$name" ]; then echo "$name"; fi; done')
    records = {}
    for name in found.decode().split():
        if name not in FILES:
            raise ValueError("Unrecognised device save name")
        records[name] = device.run(f"cat files/{name}")
        validate(name, records[name])
    return records


def restore(device, records):
    for name, data in records.items():
        validate(name, data)
    stage = device.run("mkdir -p files && mktemp -d files/.bharat-transfer.XXXXXX").decode().strip()
    if not re.fullmatch(r"files/\.bharat-transfer\.[A-Za-z0-9]+", stage):
        raise RuntimeError("Could not create a staging directory on the device")
    names = " ".join(records)
    try:
        for name, data in records.items():
            device.run(f"cat > {stage}/{name}", data)
            if device.run(f"cat {stage}/{name}") != data:
                raise RuntimeError(f"Device readback differed for {name}")
        device.ensure_stopped()
        device.run(f"""
set -e
mkdir {stage}/previous
for name in {names}; do
    if [ -f "files/$name" ]; then
        cp "files/$name" "{stage}/previous/$name"
    elif [ -e "files/$name" ]; then
        exit 8
    fi
done
applied=''
rollback() {{
    for name in $applied; do
        if [ -f "{stage}/previous/$name" ]; then
            mv -f "{stage}/previous/$name" "files/$name"
        else
            rm -f "files/$name"
        fi
    done
}}
trap rollback EXIT
for name in {names}; do
    mv -f "{stage}/$name" "files/$name"
    applied="$applied $name"
done
trap - EXIT
""")
    finally:
        device.run(f"rm -rf {stage}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--adb", default="adb")
    parser.add_argument("--serial")
    parser.add_argument("--package", required=True)
    sub = parser.add_subparsers(dest="action", required=True)
    backup = sub.add_parser("backup")
    backup.add_argument("archive", type=Path)
    install = sub.add_parser("restore")
    install.add_argument("archive", type=Path)
    install.add_argument("--previous", type=Path, required=True,
                         help="Write the target's previous profile to this new archive")
    args = parser.parse_args()
    try:
        device = Android(args.adb, args.serial, args.package)
        device.ensure_stopped()
        if args.action == "backup":
            records = snapshot(device)
            if not records:
                raise ValueError("The selected package has no saved profile")
            write_archive(args.archive, device.package, records)
        else:
            records = read_archive(args.archive)
            if not records:
                raise ValueError("The archive has no saved profile")
            write_archive(args.previous, device.package, snapshot(device))
            restore(device, records)
        print(f"{args.action.title()} completed for {len(records)} save files.")
    except (OSError, RuntimeError, ValueError, zipfile.BadZipFile, subprocess.TimeoutExpired) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
