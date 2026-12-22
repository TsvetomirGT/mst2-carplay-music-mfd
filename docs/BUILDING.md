# Building the jar

You need Linux or macOS with a JDK (tested with 21), Python 3, `patch`, and the firmware package that
matches your unit. The HMI version is the `VERSION=` line in `/tsd/hmi/runHMI.sh`. Trust that line, not
the train name: the unit this was made on reports train P0480T and yet runs the HMI of P0478T.

## 1. Get `MIBHMI.jar`

In the firmware package the HMI is
`cpu/hmipq_EU_stdNavi_stdPQ_vw/<n>/default/cpu_hmipq_..._default.tar.gz` (the name depends on region and
variant). Inside it is `tsd.mibstd2.hmi.ifs`, an LZO-compressed QNX image that holds the HMI's Java code
as an IBM J9 JXE.

```sh
pip install python-lzo
git clone https://github.com/luka-dev/jxe2jar

tar xzf cpu_hmipq_*_default.tar.gz
python3 tools/extract_ifs.py "$(find . -name tsd.mibstd2.hmi.ifs)" ifs
python3 tools/fix_jxe_crc.py ifs/tsd/hmi/ifs/MIBHMI.jxe MIBHMI.fixed.jxe
python3 jxe2jar/src/jxe2jar.py MIBHMI.fixed.jxe MIBHMI.jar
```

`fix_jxe_crc.py` only matters for packages whose JXE was patched without updating its checksum
("CP off" packages, for example); it leaves a correct file as it is. Its output is for the conversion
only, **never copy it to the unit**.

## 2. Build

```sh
./build.sh /path/to/MIBHMI.jar /path/to/jxe2jar
```

The script decompiles `CurrentStationInfo` with the CFR that ships with jxe2jar, applies
`patches/CurrentStationInfo.patch`, compiles it with `CarPlayNowPlaying` against the unit's own class
library, sets the class file version the unit accepts, and runs the bytecode verifier. The result is
`sdcard/custom/java/CarPlayNowPlaying.jar`.

If the patch does not apply, your HMI has different code. Do not force it.

## 3. Check

With CFR 0.152 and javac 21, HMI `.93` and `.120` both give exactly the classes that run in the test car:

```
293abb2e300028e10e7a821c482997c6c66d6cdb41c8646e8c1ccee8cba8ac65  CarPlayNowPlaying.class
25216a78f36b80bc70ba9658c693e84d1dfcbc7e73235a7c05130121f18cbd48  CurrentStationInfo.class
```

Compare with `sha256sum build/classes/de/vw/mib/bap/mqbpq/audiosd/functions/*.class`. Another JDK may
give different but equally valid classes. The jar's own checksum always differs, since it stores timestamps.

## Rules for code that runs on the unit

The HMI runs on IBM J9 with a Foundation 1.1 class library (`-jcl:foun11`), roughly Java 1.4:

- class file version 46
- no `StringBuilder`, so no `+` on strings unless the compiler can fold it; use `StringBuffer`
- no class literals (`Foo.class`), so lock on an `Object` instead
- no generics, regular expressions or `java.util.concurrent`
