#!/bin/ksh
# CarPlayNowPlaying uninstaller. Runs WITHOUT the toolbox SD card.
echo "This script will remove the CarPlayNowPlaying patch."
echo "NOTE: NEVER interrupt the process with -Back- button or removing SD Card!"
echo

JAR_DIR="/tsd/hmi/HMI/jar/"
JAR=CarPlayNowPlaying.jar
HMI_SH=/tsd/hmi/runHMI.sh

# Mount system partition in read/write mode
. /tsd/etc/persistence/esd/scripts/util_mount.sh

# Delete ONLY our own line, so other mods that patch runHMI.sh stay intact.
if grep -q "$JAR" ${HMI_SH} 2>/dev/null; then
	sed -i "/$JAR/d" $HMI_SH
	echo "Removed CarPlayNowPlaying bootclasspath entry from $HMI_SH."
else
	echo "$HMI_SH has no CarPlayNowPlaying entry."
fi

if [ -f $JAR_DIR$JAR ]; then
	rm -f $JAR_DIR$JAR 2>&1
	echo "$JAR removed."
else
	echo "File not found - CarPlayNowPlaying is not installed."
fi

# Mount system partition in read/only mode
. /tsd/etc/persistence/esd/scripts/util_mount_ro.sh

echo
echo "Done. Please reboot the unit to apply changes."
exit 0
