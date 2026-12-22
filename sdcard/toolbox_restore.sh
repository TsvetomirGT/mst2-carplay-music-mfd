#!/bin/ksh
# Undo of step 1 (rename to toolbox.sh and run as custom script): restores template and generated iAP2 config.
. /tsd/etc/persistence/esd/scripts/util_mount.sh
for f in /tsd/etc/sal/carplay/iap2.cfg /tsd/var/sal/carplay/iap2.cfg; do
	if [ -f $f.orig ]; then
		cp $f.orig $f && echo "Restored $f"
	elif [ -f $f ]; then
		sed -i '/^\[nowplaying\]/,/^\[/ s/^enable=yes/enable=no/' $f
		echo "Set enable=no in $f"
	fi
done
. /tsd/etc/persistence/esd/scripts/util_mount_ro.sh
echo "Done. Reboot the unit."
exit 0
