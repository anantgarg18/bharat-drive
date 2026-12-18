import struct
import unittest

from normalize_vulkan_manifest import ANDROID, VULKAN, normalize


def fixture(keys):
    strings = ["uses-feature", ANDROID, "name", "required", "version",
               "true", "false", "1", "4194307", *VULKAN]
    # UTF-8 pool with short lengths, as in this manifest fixture.
    pool = bytearray()
    offsets = []
    for text in strings:
        offsets.append(len(pool))
        value = text.encode()
        pool += bytes([len(text), len(value)]) + value + b"\0"
    pool.extend(b"\0" * (-len(pool) % 4))
    first = 28 + len(strings)*4
    chunks = bytearray(struct.pack("<HHIIIIII", 1, 28, first+len(pool),
                                   len(strings), 0, 0x100, first, 0))
    chunks += struct.pack("<"+"I"*len(offsets), *offsets) + pool
    offsets = []
    for key in keys:
        offsets.append(8 + len(chunks) + 36)
        required, version = VULKAN[key]
        chunks += struct.pack("<HHIIIIIHHHHHH", 0x102, 16, 96, 0, 0xffffffff,
                              0xffffffff, 0, 20, 20, 3, 0, 0, 0)
        for attr, value in [
            ("name", key), ("required", str(required).lower()), ("version", str(version)),
        ]:
            index = strings.index(value)
            chunks += struct.pack("<IIIHBBI", 1, strings.index(attr), index, 8, 0, 3, index)
    return struct.pack("<HHI", 3, 8, 8+len(chunks)) + chunks, offsets


class VulkanManifestTest(unittest.TestCase):
    def test_exact_feature_types_and_idempotence(self):
        binary, starts = fixture(VULKAN)
        patched = normalize(binary)
        self.assertEqual(len(binary), len(patched))
        for at, (required, version) in zip(starts, VULKAN.values()):
            self.assertEqual(binary[at:at+20], patched[at:at+20])
            self.assertEqual(struct.unpack_from("<BI", patched, at+35),
                             (0x12, 0xffffffff if required else 0))
            self.assertEqual(struct.unpack_from("<BI", patched, at+55), (0x10, version))
        self.assertEqual(patched, normalize(patched))

    def test_missing_feature_rejected(self):
        binary, _ = fixture(["android.hardware.vulkan.level"])
        with self.assertRaisesRegex(ValueError, "Missing Vulkan"):
            normalize(binary)
