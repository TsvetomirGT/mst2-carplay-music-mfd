#!/bin/sh
# Builds sdcard/custom/java/CarPlayNowPlaying.jar from this repository and YOUR unit's MIBHMI.jar.
#
#   ./build.sh /path/to/MIBHMI.jar /path/to/jxe2jar
#
# MIBHMI.jar : converted from the unit's own firmware, see docs/BUILDING.md
# jxe2jar    : checkout of https://github.com/luka-dev/jxe2jar (CFR and the J9 class library)
# Needs a JDK that still supports -source 8 (tested with 21), python3 and patch.
set -eu
[ $# -eq 2 ] || { sed -n '2,9p' "$0"; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
MIB=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
J2J=$(cd "$2" && pwd)
CFR=$J2J/tools/cfr-0.152.jar
JCL=$J2J/libs/jcl/MIBstd2_FW_0516
PKG=de/vw/mib/bap/mqbpq/audiosd/functions
CLS=de.vw.mib.bap.mqbpq.audiosd.functions
for f in "$MIB" "$CFR" "$JCL/core-jcl.jar" "$JCL/jcl.jar"; do
    [ -f "$f" ] || { echo "missing: $f"; exit 1; }
done

B=$HERE/build
rm -rf "$B"
mkdir -p "$B/src" "$B/classes" "$B/verify"

echo "-- decompile CurrentStationInfo from the firmware"
java -jar "$CFR" "$MIB" --jarfilter "$CLS.CurrentStationInfo" --outputdir "$B/src" >/dev/null 2>&1
[ -f "$B/src/$PKG/CurrentStationInfo.java" ] || { echo "class not found in $MIB"; exit 1; }

echo "-- apply patches/CurrentStationInfo.patch"
patch -s -F0 -d "$B/src" -p1 < "$HERE/patches/CurrentStationInfo.patch"
cp "$HERE/src/$PKG/CarPlayNowPlaying.java" "$B/src/$PKG/"

echo "-- compile"
javac -nowarn -Xlint:none -source 8 -target 8 -encoding UTF-8 \
    -bootclasspath "$JCL/core-jcl.jar:$JCL/jcl.jar" -cp "$MIB" \
    -d "$B/classes" "$B/src/$PKG/CurrentStationInfo.java" "$B/src/$PKG/CarPlayNowPlaying.java"
[ "$(find "$B/classes" -type f | wc -l)" -eq 2 ] || { echo "expected exactly 2 classes"; exit 1; }

# The unit's J9 is a Java 1.4 level VM: class file version 46, no StringBuilder, no ldc of a class.
python3 - "$B/classes" <<'PY'
import os, sys
for root, _, files in os.walk(sys.argv[1]):
    for name in files:
        path = os.path.join(root, name)
        data = bytearray(open(path, 'rb').read())
        if b'java/lang/StringBuilder' in data:
            sys.exit(name + ': uses StringBuilder, which the unit does not have')
        data[4:8] = b'\x00\x00\x00\x2e'
        open(path, 'wb').write(data)
PY

echo "-- verify"
javac -nowarn -d "$B/verify" "$HERE/tools/Verify.java"
java -Xverify:all -cp "$B/verify:$B/classes:$MIB" Verify "$CLS.CarPlayNowPlaying" "$CLS.CurrentStationInfo"

mkdir -p "$HERE/sdcard/custom/java"
(cd "$B/classes" && jar cf "$HERE/sdcard/custom/java/CarPlayNowPlaying.jar" de)
echo "built sdcard/custom/java/CarPlayNowPlaying.jar"
