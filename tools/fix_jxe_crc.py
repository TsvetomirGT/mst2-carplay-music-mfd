#!/usr/bin/env python3
"""Recompute the zip CRC of rom.classes in a JXE, so that jxe2jar accepts it.

Some firmware packages ship a binary-patched MIBHMI.jxe whose stored CRC was never updated.
The unit does not care, Python's zipfile does. Only the copy you convert needs this;
never put the result back on the unit.

usage: fix_jxe_crc.py IN.jxe OUT.jxe
"""
import struct
import sys
import zipfile
import zlib

if len(sys.argv) != 3:
    raise SystemExit(__doc__)
data = bytearray(open(sys.argv[1], "rb").read())
with zipfile.ZipFile(sys.argv[1]) as z:
    infos = z.infolist()
    central = z.start_dir
for info in infos:
    if info.compress_type == zipfile.ZIP_STORED:
        h = info.header_offset
        name, extra = struct.unpack_from("<HH", data, h + 26)
        start = h + 30 + name + extra
        crc = zlib.crc32(data[start:start + info.file_size]) & 0xFFFFFFFF
        if crc != info.CRC:
            struct.pack_into("<I", data, h + 14, crc)
            struct.pack_into("<I", data, central + 16, crc)
            print("fixed %s: %08x -> %08x" % (info.filename, info.CRC, crc))
    central += 46 + sum(struct.unpack_from("<HHH", data, central + 28))
open(sys.argv[2], "wb").write(data)
