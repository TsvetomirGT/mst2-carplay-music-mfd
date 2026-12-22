#!/bin/ksh
# CarPlay music on the MFA, step 1: let the iAP2 driver receive now playing data.
# Enables [nowplaying] in BOTH the template (/tsd/etc/sal/carplay/iap2.cfg)
# and the generated copy the iAP2 driver actually uses (/tsd/var/sal/carplay/iap2.cfg).
# Run it with: GEM -> MIB STD2 Toolbox -> Tools -> "Run toolbox.sh script from the root of the Toolbox drive"
# Undo: rename toolbox_restore.sh to toolbox.sh and run it.
TPL=/tsd/etc/sal/carplay/iap2.cfg
GEN=/tsd/var/sal/carplay/iap2.cfg
VOL=""
for i in /media/mp00*; do
	if [ -f $i/toolbox.sh ]; then VOL=$i; fi
done
if [ -z "$VOL" ]; then echo "Aborted: SD drive not found"; exit 1; fi
mkdir -p $VOL/carplay_nowplaying_backup

np_on() {
	if [ ! -f $1 ]; then echo 0; return; fi
	sed -n '/^\[nowplaying\]/,/^\[/p' $1 | grep -c '^enable=yes'
}

status() {
	echo "=== $(date)"
	for f in $TPL $GEN; do
		echo "--- $f"
		ls -la $f 2>&1
		sed -n '/^\[nowplaying\]/,/^enable/p' $f 2>&1
	done
}

status > $VOL/carplay_nowplaying_backup/status_before.txt 2>&1

if [ "$(np_on $TPL)" = "1" ] && [ "$(np_on $GEN)" = "1" ]; then
	echo "NowPlaying is already enabled in both files. Nothing to do."
	exit 0
fi

. /tsd/etc/persistence/esd/scripts/util_mount.sh
for f in $TPL $GEN; do
	if [ ! -f $f ]; then echo "Missing: $f"; continue; fi
	if [ "$(np_on $f)" = "1" ]; then echo "Already enabled: $f"; continue; fi
	b=$(echo $f | sed 's#/#_#g')
	[ -f $VOL/carplay_nowplaying_backup/$b.orig ] || cp $f $VOL/carplay_nowplaying_backup/$b.orig
	[ -f $f.orig ] || cp $f $f.orig
	sed -i '/^\[nowplaying\]/,/^\[/ s/^enable=no/enable=yes/' $f
	if [ "$(np_on $f)" = "1" ]; then echo "Enabled: $f"; else echo "ERROR: could not change $f"; fi
done
. /tsd/etc/persistence/esd/scripts/util_mount_ro.sh
status > $VOL/carplay_nowplaying_backup/status_after.txt 2>&1
sync
echo
echo "Done. Continue with step 2 (Enable CarPlayNowPlaying), then reboot the unit."
exit 0
