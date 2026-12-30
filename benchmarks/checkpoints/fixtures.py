"""Independent little-endian fixtures and malformed cases for the 2.24 probe."""
import re
import struct
import zlib

from build import ROOT

MAX = 2**64 - 1


def doubles(values):
    return struct.pack(f"<{len(values)}d", *values)


def envelope(kind, body):
    return struct.pack("<8sHBBQI", b"MFPMOD1\0", 1, kind, 0, len(body), zlib.crc32(body)) + body


def converter(p=2, q=3, offset=2, mode=1, history=None, revision=1):
    if history is None:
        history = [-0.0] + [i / 64 for i in range(47)]
    return struct.pack("<BB4Q", revision, mode, p, q, offset, len(history)) + doubles(history)


def replace(data, pos, value):
    return data[:pos] + value + data[pos + len(value):]


def fixtures(out):
    text = (ROOT / "tests/PredictionLegacyFixtures.inc").read_text()
    legacy = b"".join(bytes.fromhex(s) for s in re.findall("'([0-9A-F]+)'", text))
    coeffs = struct.pack("<Q2d", 2, 0.125, -1.0)
    glm = envelope(5, bytes([1, 0, 0, 0, 0, 0, 1, 0]) + coeffs)
    pls = envelope(6, bytes([1, 1, 0, 0, 0, 0, 0, 0]) + doubles([0.75]) + coeffs)
    sos = struct.pack("<Q", 2) + doubles([
        0.5, 0.25, 0.125, -0.5, 0.25, -0.0, 0.0625,
        1.0, -0.75, 0.125, 0.25, -0.125, 0.5, -0.25])
    rate = converter()
    pair = envelope(7, sos) + envelope(8, rate)
    (out / "fixtures.bin").write_bytes(legacy + glm + pls + pair * 2)
    records = []

    def reject(kind, data, cap=MAX, max_read=None):
        bound = len(data) if max_read is None else max_read
        records.append(struct.pack("<IQII", kind, cap, bound, len(data)) + data)

    for kind, body, cap in [(7, sos, 14), (8, rate, 48)]:
        good = envelope(kind, body)
        for n in range(len(good)):
            reject(kind, good[:n])
        for pos in (0, 8, 10, 11, 20, 24, len(good) - 1):
            reject(kind, replace(good, pos, bytes([good[pos] ^ 1])))
        reject(kind, good, 0, 0)
        reject(kind, good, cap - 1, 24)
        reject(kind, replace(good, 12, struct.pack("<Q", MAX)), MAX, 24)
        reject(kind, replace(good, 12, struct.pack("<Q", 2**31)), MAX, 24)
        for invalid in (b"", body[:-1], body + b"\0"):
            reject(kind, envelope(kind, invalid))
        for value in (float("nan"), float("inf"), -float("inf")):
            reject(kind, envelope(kind, replace(body, len(body)-8, doubles([value]))))
    reject(7, envelope(8, rate), MAX, 24)
    reject(8, envelope(7, sos), MAX, 24)
    for n in (0, 1, 3, 2**32, MAX):
        reject(7, envelope(7, replace(sos, 0, struct.pack("<Q", n))))
    for pos, value in [(8, float("inf")), (32, 1.25), (40, -1.0), (88, 2.0)]:
        reject(7, envelope(7, replace(sos, pos, doubles([value]))))
    for body in (converter(revision=2), converter(mode=3), converter(p=0),
                 converter(q=0), converter(p=513), converter(q=513),
                 converter(p=4, q=6), converter(offset=3), converter(offset=MAX),
                 converter(mode=0, offset=0), converter(mode=2, offset=0),
                 converter(mode=0, offset=1, history=[0.0]*48),
                 converter(mode=2, offset=0, history=[-0.0]*48),
                 converter(p=1, q=1, offset=0, history=[]),
                 converter(history=[0.0]*47), converter(history=[0.0]*49),
                 replace(rate, 26, struct.pack("<Q", MAX))):
        reject(8, envelope(8, body))
    reject(8, replace(envelope(8, rate), 12, struct.pack("<Q", 131107)), MAX, 24)
    (out / "invalid.bin").write_bytes(b"".join(records))
    return len(records)
