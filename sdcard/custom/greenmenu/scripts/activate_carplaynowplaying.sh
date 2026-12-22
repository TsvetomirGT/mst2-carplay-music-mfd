#!/bin/ksh
# CarPlayNowPlaying installer: CarPlay title/artist/album on the cluster MFA instead of "Apple CarPlay".
# Installs CarPlayNowPlaying.jar -> /tsd/hmi/HMI/jar/, loaded via runHMI.sh bootclasspath (prepended).
# Same pattern as the toolbox's own activate_speedwarnfix.sh. Built for HMI H29.319.93 / H29.319.120 (PQ).
JAR_DIR="/tsd/hmi/HMI/jar/"
JAR=CarPlayNowPlaying.jar
HMI_SH=/tsd/hmi/runHMI.sh
BU=/tsd/hmi/runHMI.sh.bak
HOOK_SH=/tsd/etc/persistence/esd/scripts/check_reset.sh

export TOPIC=carplaynowplaying
export MIBPATH=$HMI_SH
export SDPATH=$TOPIC/runHMI.sh
export TYPE="file"

echo "This script will install the CarPlayNowPlaying patch:"
echo "CarPlay song info on the cluster instead of 'Apple CarPlay'."
echo "NOTE: NEVER interrupt the process with -Back- button or removing SD Card!"
echo

# Include info utility
. /tsd/etc/persistence/esd/scripts/util_info.sh

# Locate Toolbox drive
. /tsd/etc/persistence/esd/scripts/util_checksd.sh

# --- safety checks, nothing is changed before these pass ---
if [ ! -f "$HMI_SH" ]; then
	echo "Aborted. $HMI_SH not found on this unit."
	exit 1
fi
if ! grep -q '^VERSION=H29.319.93$' ${HMI_SH} && ! grep -q '^VERSION=H29.319.120$' ${HMI_SH}; then
	echo "Aborted. This patch is only built for HMI H29.319.93 and H29.319.120."
	grep '^VERSION=' ${HMI_SH}
	exit 1
fi
if [ ! -e "$VOLUME/custom/java/$JAR" ]; then
	echo "Aborted. Cannot open $VOLUME/custom/java/$JAR!"
	exit 1
fi
if [ ! -f "$HOOK_SH" ]; then
	echo "Aborted. $HOOK_SH (toolbox reset safety net) missing on unit."
	echo "Update the MIB STD2 Toolbox to the latest version first."
	exit 1
fi

# Mount system partition in read/write mode
. /tsd/etc/persistence/esd/scripts/util_mount.sh

# --- install the jar FIRST and verify the copy ---
echo "-- Installing $JAR..."
cp -f $VOLUME/custom/java/$JAR $JAR_DIR$JAR 2>&1
chmod a+rwx $JAR_DIR$JAR
JSRC_SZ=$(ls -la $VOLUME/custom/java/$JAR 2>/dev/null | awk '{print $5}')
JDST_SZ=$(ls -la $JAR_DIR$JAR 2>/dev/null | awk '{print $5}')
if [ -z "$JDST_SZ" ] || [ "$JSRC_SZ" != "$JDST_SZ" ]; then
	echo "ERROR: $JAR did not copy (src=$JSRC_SZ dst=$JDST_SZ). Nothing else changed; aborting."
	. /tsd/etc/persistence/esd/scripts/util_mount_ro.sh
	exit 1
fi
echo "$JAR installed."

# --- backup + reset hook BEFORE the runHMI.sh patch ---
if [ ! -f $BU ]; then
	echo "Backup $HMI_SH -> $BU"
	cp $HMI_SH $BU 2>&1
fi
# Make backup to SD (backup/... on the toolbox card)
. /tsd/etc/persistence/esd/scripts/util_backup.sh
if ! grep -q 'check_reset.sh' ${HMI_SH}; then
	echo "Adding reset hook to $HMI_SH"
	sed -i "1a\ksh $HOOK_SH &" $HMI_SH
else
	echo "Reset hook already present in $HMI_SH."
fi

# --- patch runHMI.sh: prepend our jar to the boot classpath ---
echo "-- Patching $HMI_SH..."
if ! grep -q "$JAR" ${HMI_SH}; then
	sed -i '/^BOOTCLASSPATH="\$BOOTCLASSPATH/!s/\(^BOOTCLASSPATH=.*$\)/\1\nBOOTCLASSPATH="$BOOTCLASSPATH -Xbootclasspath\/p:$MIBJAR\/CarPlayNowPlaying.jar"/' $HMI_SH
fi
if grep -q "$JAR" ${HMI_SH}; then
	echo "$HMI_SH is patched."
else
	echo "ERROR: could not patch $HMI_SH. Removing the jar again."
	rm -f $JAR_DIR$JAR
	. /tsd/etc/persistence/esd/scripts/util_mount_ro.sh
	exit 1
fi

# Mount system partition in read/only mode
. /tsd/etc/persistence/esd/scripts/util_mount_ro.sh

echo
echo "Completed. Please reboot the unit to apply changes."
echo "To undo: use 'Disable CarPlayNowPlaying' in this menu,"
echo "or drop an empty file named 'reset' at the root of an SD card and reboot."
exit 0
