# How it works, and how it was found

All of this comes from a PQ unit with MU 0480 and HMI `H29.319.93`.

## The data path

```
iPhone ──iAP2──> mm-ipod ──PPS file──> CarPlayNowPlaying ──> CurrentStationInfo ──BAP──> cluster
                 (QNX driver)          (this project)        (stock HMI, patched)
```

Every part of this existed already. The driver can receive now playing data but is told not to, and the
HMI can send three lines of text to the cluster but has a fixed string for CarPlay.

### 1. The iAP2 driver

`mm-ipod` talks to the phone and publishes what it learns as QNX PPS objects:

```
mm-ipod -d iap2,config=/tsd/var/sal/carplay/iap2.cfg,probe,ppsdir=/pps/services/multimedia/iap2 ...
```

The stock configuration has:

```ini
[nowplaying]
enable=no
```

With `enable=yes` a new object appears, `/pps/services/multimedia/iap2/nowplaying`, one
`key:encoding:value` per line (shortened):

```
[n]@nowplaying
MediaItemTitle::Song title
MediaItemArtist::Artist
MediaItemAlbumTitle::Album
MediaItemPlaybackDurationInMilliseconds::196551
PlaybackAppName::Music
PlaybackElapsedTimeInMilliseconds::189119
PlaybackStatus::Playing
```

There is also genre, composer, track number, queue position, shuffle and repeat, and an artwork
identifier. This project uses only title, artist and album.

**There are two copies of the configuration.** `/tsd/etc/sal/carplay/iap2.cfg` is the template and
`/tsd/var/sal/carplay/iap2.cfg` is the generated copy that the driver reads. The copy is *not*
regenerated on every boot, so changing only the template does nothing. The script changes both.

### 2. The HMI

On PQ the audio page of the cluster is fed by BAP "AudioSD":
`de.vw.mib.bap.mqbpq.audiosd.functions.CurrentStationInfo` fills `infotext_1`, `infotext_2` and
`infotext_3`. For smartphone sources it goes through `setBapCurrentStationInfoInfoTextsForMirrorLink`,
where the CarPlay case is the constant "Apple CarPlay".

The patch adds three things:

- `init()` registers the object with `CarPlayNowPlaying`
- the CarPlay case uses title, artist and album when there are any
- `carPlayNowPlayingChanged()` retriggers the class's own update timer, and only while CarPlay is the
  audio source (`lastAudioComponent == 6`). The update then runs where the stock code runs it,
  not on the reader thread

`CarPlayNowPlaying` is a minimum priority daemon thread that reads the PPS object once a second, up to
about 16 KB, and reports only real changes. Every error is swallowed on purpose: the worst case
should be the stock text, never a broken HMI.

The rest of the patch replaces string concatenation and generics in decompiled code, which the unit's
Java does not support.

### 3. Loading it

The HMI is a romized JXE and cannot be edited in place. J9 accepts `-Xbootclasspath/p:`, so classes from
a jar win over those in the JXE. The installer adds one line to `/tsd/hmi/runHMI.sh`:

```sh
BOOTCLASSPATH="$BOOTCLASSPATH -Xbootclasspath/p:$MIBJAR/CarPlayNowPlaying.jar"
```

This is how the MIB STD2 Toolbox loads its own HMI mods.

## What did not work

**Asking the CarPlay service.** The HMI talks to the native CarPlay service
(`tsd.mibstd2.sal.main`) over an interface called DSI. That interface has a now playing attribute
(`ATTR_NOWPLAYINGDATA = 3`) that the HMI never subscribes to, so the first version subscribed to it.
A logging build showed that no event ever arrives: the service never forwards this data, it only handles
call information. Reading the driver's PPS object skips the service altogether.

**Changing only the template configuration.** See above.

## Useful facts

- **The train name can be wrong.** The unit reports P0480T but its HMI is `.93`, which belongs to P0478T;
  most likely one module was skipped in an earlier update. Always check `VERSION=` in `runHMI.sh`.
- The two patched-against classes are the same in `.93` and `.120`: both build to identical output.
- The IFS is a normal QNX image: the size of the startup part is at offset `0x20`, followed by LZO1X
  blocks, each with a 16-bit big endian length, ending with a zero length. `tools/extract_ifs.py` reads it.
- A JXE is a zip file holding an uncompressed `rom.classes`.
- `sed -n '/^\[nowplaying\]/,/^enable/p' /tsd/var/sal/carplay/iap2.cfg` shows whether the setting is on.

## Not possible this way

- **Album art** on the MFA: it is a text page.
- **Turn-by-turn arrows**: the driver has no configuration section for route guidance. That needs native
  hooks and is a separate project.
