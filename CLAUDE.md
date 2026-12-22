# CLAUDE.md

Guidance for coding agents working in this repository.

## What this is

A mod for MIB2 STD2 **PQ** head units (Technisat/Preh, Volkswagen). It shows CarPlay title, artist and
album on the monochrome cluster display. It runs in a car, on a unit that is hard to recover, so a
mistake here costs more than a failed test.

Read `docs/HOW_IT_WORKS.md` before changing behaviour and `docs/BUILDING.md` before building.

## Layout

- `src/.../CarPlayNowPlaying.java`: original code, polls the iAP2 driver's PPS object
- `patches/CurrentStationInfo.patch`: change to a Volkswagen HMI class, applied to CFR 0.152 output
- `build.sh`: decompile, patch, compile, set class version, verify, package
- `tools/`: firmware unpacking and the class verifier
- `sdcard/`: what the user copies to the MIB STD2 Toolbox card (ksh scripts and a GEM screen)

## Build and check

```sh
./build.sh /path/to/MIBHMI.jar /path/to/jxe2jar
```

`MIBHMI.jar` comes from the user's own firmware and is not in the repository. Without it you cannot
build: ask the user for it, do not look for a copy online and do not stub the Volkswagen classes to
make the build pass. The build must end with two `verified` lines and exactly two classes in the jar.
There is no emulator for the unit. A passing build is not a test in a car, so never report it as one.

## Rules for the Java code

It runs on IBM J9 with a Foundation 1.1 library, roughly Java 1.4:

- no `StringBuilder`, so no `+` on non-constant strings; use `StringBuffer`
- no class literals, generics, enhanced `for`, autoboxing, lambdas, regex or `java.util.concurrent`
- class file version 46 (`build.sh` sets it)
- never let an exception escape into the HMI: the fallback is the stock "Apple CarPlay" text
- never touch BAP objects from the reader thread; retrigger the stock update timer instead
- no blocking work in `init()`, and no logging or file writes on the unit in a release

## Rules for the scripts

- ksh on QNX with few tools and old versions of them: keep to plain `sed`, `grep`, `awk`, `cp`, `ls`.
  No bash features, no `sha256sum`, no `mktemp`
- LF line endings only
- check everything first, change afterwards; back up before editing, and check the result
- `runHMI.sh` is shared with other mods: add and remove only our own line, never restore the whole file
- keep the HMI version check and the reset hook requirement in the installer. Do not loosen either to
  make it "work" on another unit
- the system partition is read-only: mount it with the Toolbox's `util_mount.sh` and always finish with
  `util_mount_ro.sh`, on error paths too
- `iap2.cfg` exists twice (template and generated copy); change both

## Porting to another HMI version

1. Build against that version's `MIBHMI.jar`. If the patch does not apply cleanly, stop and compare the
   classes by hand; do not raise the patch fuzz.
2. Check that `lastAudioComponent == 6` and the `case 2` branch still mean CarPlay there.
3. Only then add the version to `activate_carplaynowplaying.sh`, and list it in the README as untested
   until somebody has run it in a car.

MQB units use other classes (`mqbab2`), so this patch does not carry over.

## Do not commit

- firmware, JXE, IFS, jars, or decompiled Volkswagen sources (`build/` holds some; it is ignored)
- logs, Toolbox backups or uncropped photos from a unit: they can hold serial numbers, locations and phone details

## Helping someone install

Say plainly that it is at their own risk and tested on one car. Have them check `VERSION=` in
`/tsd/hmi/runHMI.sh` first, and make sure they know the recovery step (an empty `reset` file on an SD
card) **before** they install.
