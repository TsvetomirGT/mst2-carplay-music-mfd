# CarPlay music on the PQ cluster (MIB2 STD2)

Shows the **title, artist and album** of what CarPlay is playing on the monochrome
multifunction display (MFA / MFD) of PQ platform Volkswagens, where the stock MIB2 Standard
(Technisat/Preh, "MST2") only ever shows the words "Apple CarPlay".

![The cluster display showing artist, title and album of a song playing in CarPlay](docs/mfa.jpg)

*Photo of an early build, which had the artist on the first line. The current version puts the title first:*

| | |
|---|---|
| Line 1 | title |
| Line 2 | artist |
| Line 3 | album |

It works with whatever app is playing through CarPlay, updates about once a second, and
non-Latin text works (Cyrillic was checked on the car). When there is no track information the
display falls back to the stock "Apple CarPlay".

> **At your own risk.** This changes files on the head unit. It is tested on **one** car.
> Not affiliated with Volkswagen, Technisat, Preh or Apple.

## Tested on

| | |
|---|---|
| Car | VW Passat B7 (2011), monochrome MFA cluster, retrofitted unit |
| Unit | Discover Media, MIB2 STD2 PQ, `5C0035680F` |
| Software | MU 0480 (`MST2_EU_VW_PQ_P0480T`) |
| HMI | `H29.319.93` |

HMI `H29.319.120` is accepted by the installer too: the patch builds to byte-identical classes
against it, but **nobody has run it in a car yet**. Every other HMI version is refused. MQB units
use different cluster code and are not covered.

## What is in here

| Path | |
|---|---|
| `src/` | the reader for the CarPlay now playing data |
| `patches/` | the change to the HMI's `CurrentStationInfo` class |
| `build.sh`, `tools/` | builds the jar from your own firmware |
| `sdcard/` | installer for the [MIB STD2 Toolbox](https://github.com/olli991/mib-std2-pq-zr-toolbox) SD card |
| [`docs/HOW_IT_WORKS.md`](docs/HOW_IT_WORKS.md) | everything found out along the way, dead ends included |
| [`docs/BUILDING.md`](docs/BUILDING.md) | how to get `MIBHMI.jar` and build |

**The finished jar is not included**, because one of its two classes is a modified Volkswagen
class. You build it from the firmware of your own unit; it takes a few commands.

## Install

You need the latest MIB STD2 Toolbox installed on the unit, and its SD card. Keep the engine
running or the battery on a charger, and never interrupt a script.

1. Build the jar: [`docs/BUILDING.md`](docs/BUILDING.md).
2. Copy the **contents** of `sdcard/` to the root of the Toolbox card, merging the `custom` folder.
   If the card already has a `toolbox.sh`, keep a copy of it.
3. Open the Green Engineering Menu (GEM), then *MIB STD2 Toolbox*:
   1. **Tools → Run toolbox.sh script from the root of the Toolbox drive.**
      Turns on the now playing data in the iAP2 driver.
   2. **Customization → GreenMenu → Copy custom Green Engineering Menu screens and scripts to unit.**
      Then close GEM and open it again.
   3. **Customization → CarPlay_now_playing → Enable CarPlayNowPlaying.**
4. Reboot the unit (hold the power knob for about 10 seconds).
5. Connect the iPhone, play something, and select the audio page on the cluster.

The SD card is not needed afterwards.

## Undo

- **Customization → CarPlay_now_playing → Disable CarPlayNowPlaying**, then reboot.
- To also revert the iAP2 setting: on the card, rename `toolbox_restore.sh` to `toolbox.sh`, run it
  the same way as in step 3.1, and reboot.

**If the HMI does not start:** put an *empty* file named `reset` in the root of an SD card, insert it
and reboot. The Toolbox's reset hook, which the installer requires, then restores the original
`runHMI.sh`.

## What it changes on the unit

| File | Change | Backup |
|---|---|---|
| `/tsd/hmi/HMI/jar/CarPlayNowPlaying.jar` | added | – |
| `/tsd/hmi/runHMI.sh` | one `BOOTCLASSPATH` line, plus the Toolbox reset hook if missing | `.bak` on the unit, and the SD card |
| `/tsd/etc/sal/carplay/iap2.cfg` | `[nowplaying] enable=yes` | `.orig` on the unit, and the SD card |
| `/tsd/var/sal/carplay/iap2.cfg` | `[nowplaying] enable=yes` | `.orig` on the unit, and the SD card |

No firmware is flashed and no stock binary is modified.

## Before you post logs

The Toolbox backup folder is named after the unit's serial number, and the iAP2 log can hold
details of your phone. Remove them before attaching anything to an issue.

## Credits

- [MIB STD2 Toolbox](https://github.com/olli991/mib-std2-pq-zr-toolbox) by olli991, lprot and contributors:
  the installer follows its pattern and uses its helper scripts on the unit
- [jxe2jar](https://github.com/luka-dev/jxe2jar) by luka-dev, and [CFR](https://www.benf.org/other/cfr/)

## License

[MIT](LICENSE) for the original work in this repository. It does not cover Volkswagen's code: the few
context lines in `patches/`, and whatever you extract from your firmware, stay under their owners' terms.
