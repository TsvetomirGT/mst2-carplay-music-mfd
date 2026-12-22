#!/usr/bin/env python3
"""Unpack an LZO-compressed QNX IFS from a MIB2 STD2 unit (tsd.mibstd2.hmi.ifs).

usage: extract_ifs.py tsd.mibstd2.hmi.ifs OUTDIR      (needs: pip install python-lzo)
"""
import os
import struct
import sys

import lzo

BLOCK = 0x10000


def decompress(raw):
    """startup header, startup_size at 0x20, then [u16 big endian length][LZO1X block]... ending in 0."""
    if raw[:4] != b"\xeb\x7e\xff\x00":
        raise SystemExit("not a QNX IFS (startup header signature missing)")
    pos = struct.unpack_from("<I", raw, 0x20)[0]
    out = []
    while True:
        size = struct.unpack_from(">H", raw, pos)[0]
        pos += 2
        if size == 0:
            return b"".join(out)
        out.append(lzo.decompress(raw[pos:pos + size], False, BLOCK))
        pos += size


def extract(image, outdir):
    if image[:7] != b"imagefs":
        raise SystemExit("no imagefs header after decompression")
    root = os.path.realpath(outdir)
    dir_size, pos = struct.unpack_from("<II", image, 12)
    while pos < dir_size:
        size, _, _, mode = struct.unpack_from("<HHII", image, pos)
        if size == 0:
            break
        if mode & 0xF000 == 0x8000:
            offset, length = struct.unpack_from("<II", image, pos + 24)
            name = image[pos + 32:pos + size].split(b"\0")[0].decode()
            path = os.path.realpath(os.path.join(root, name))
            if not path.startswith(root + os.sep):
                raise SystemExit("unsafe path in image: " + name)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(image[offset:offset + length])
            print("%10d  %s" % (length, name))
        pos += size


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    with open(sys.argv[1], "rb") as f:
        extract(decompress(f.read()), sys.argv[2])
