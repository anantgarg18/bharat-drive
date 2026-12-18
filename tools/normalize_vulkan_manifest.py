"""Normalize Vulkan feature types in an unsigned Godot 4.4.1 Android manifest.

Godot's non-Gradle exporter serializes Vulkan feature booleans and versions as
string references. Android build-tools 35 badging expects typed bool/int data.
The output APK must be zipaligned and signed after normalization.
"""
import argparse
from pathlib import Path
from struct import pack_into, unpack_from
from zipfile import ZipFile

STRING_POOL = 0x0001
START_ELEMENT = 0x0102
ANDROID = "http://schemas.android.com/apk/res/android"
VULKAN = {
    "android.hardware.vulkan.level": (False, 1),
    "android.hardware.vulkan.version": (True, 0x400003),
}


def chunks(data, offset, end):
    while offset < end:
        kind, header, size = unpack_from("<HHI", data, offset)
        if header < 8 or size < header or offset + size > end:
            raise ValueError("Invalid Android resource chunk")
        yield kind, offset, header, size
        offset += size


def pool_strings(data, offset, header):
    count, _, flags, first, _ = unpack_from("<IIIII", data, offset+8)
    utf8 = bool(flags & 0x100)

    def read_length(position):
        if utf8:
            first = data[position]
            if first & 0x80:
                return ((first & 0x7f) << 8) + data[position+1], position+2
            return first, position+1
        first, = unpack_from("<H", data, position)
        if first & 0x8000:
            second, = unpack_from("<H", data, position+2)
            return ((first & 0x7fff) << 16) + second, position+4
        return first, position+2

    strings = []
    for i in range(count):
        relative, = unpack_from("<I", data, offset+header+i*4)
        length, start = read_length(offset+first+relative)
        if utf8:
            length, start = read_length(start)
        else:
            length *= 2
        strings.append(bytes(data[start:start+length]).decode("utf-8" if utf8 else "utf-16-le"))
    return strings


def normalize(data):
    data = bytearray(data)
    root, header, size = unpack_from("<HHI", data)
    if root != 0x0003 or header != 8 or size != len(data):
        raise ValueError("Expected an Android binary XML manifest")
    strings = []
    emitted = set()
    for kind, offset, head, length in chunks(data, header, size):
        if kind == STRING_POOL:
            strings = pool_strings(data, offset, head)
        elif kind == START_ELEMENT:
            name, = unpack_from("<I", data, offset+head+4)
            if strings[name] != "uses-feature":
                continue
            start, stride, count = unpack_from("<HHH", data, offset+head+8)
            if stride != 20 or head+start+stride*count > length:
                raise ValueError("Invalid Android feature attributes")
            attributes = {}
            for at in range(offset+head+start, offset+head+start+stride*count, stride):
                ns, name, _, _, _, kind, value = unpack_from("<IIIHBBI", data, at)
                if ns < len(strings) and strings[ns] == ANDROID:
                    attributes[strings[name]] = (at, kind, value)
            feature = attributes.get("name")
            if not feature or feature[1] != 3 or strings[feature[2]] not in VULKAN:
                continue
            key = strings[feature[2]]
            required, version = VULKAN[key]
            for attr, target_kind, value in (
                ("required", 0x12, 0xffffffff if required else 0),
                ("version", 0x10, version),
            ):
                at, current_kind, current_value = attributes[attr]
                if current_kind not in (3, target_kind) or (current_kind == target_kind and current_value != value):
                    raise ValueError(f"Unexpected Vulkan attribute {key}.{attr}")
                pack_into("<IHBBI", data, at+8, 0xffffffff, 8, 0, target_kind, value)
            emitted.add(key)
    if emitted != VULKAN.keys():
        raise ValueError(f"Missing Vulkan feature records: {VULKAN.keys() - emitted}")
    return bytes(data)


def normalize_apk(source, destination):
    with ZipFile(source) as original, ZipFile(destination, "w") as output:
        for entry in original.infolist():
            name = entry.filename.upper()
            if name.startswith("META-INF/") and name.endswith((".SF", ".RSA", ".DSA", ".EC", "MANIFEST.MF")):
                continue
            data = original.read(entry)
            if entry.filename == "AndroidManifest.xml":
                data = normalize(data)
            output.writestr(entry, data)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("destination", type=Path)
    options = parser.parse_args()
    normalize_apk(options.source, options.destination)
