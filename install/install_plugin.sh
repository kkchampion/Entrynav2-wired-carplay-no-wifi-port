#!/bin/sh
# ON the unit: install the iDrive plugin "Apple CarPlay" (hmiapp/ of entry-carplay, our build with the reverse-gear
# handler). It keeps iDrive on a blank page under CarPlay (the controller moves nothing there) and tells entry_carplay
# "reverse" / "drive" from CDS driving.gear. Files uploaded to /tmp/ec-inst first (with install.sh's). Reboots at the end:
# iDrive reads its plugins only at start. Undo: uninstall.sh, or touch /var/local/data/EntryCarPlay/app.disable.
set -u
S=/tmp/ec-inst
P=/opt/hmi/data/ro/Plugins/EntryCarPlay
cd $S || exit 1
md5sum -c MD5SUMS || { echo "upload damaged: nothing installed"; exit 1; }
MISSING=$(LD_TRACE_LOADED_OBJECTS=1 LD_WARN=yes LD_BIND_NOW=yes LD_LIBRARY_PATH=/usr/local/lib:/opt/hmi/lib:/usr/lib:/lib \
    /lib/ld-linux-armhf.so.3 ./EntryCarPlay/libEntryCarPlay.so 2>&1 | grep -E 'not found|undefined symbol' || true)
[ -z "$MISSING" ] || { echo "LIBRARY CHECK FAILED - nothing changed:"; echo "$MISSING"; exit 1; }
ls /opt/hmi/data/ro/Plugins
mount -o remount,rw / || { echo "/ not writable: nothing installed"; exit 1; }
mkdir -p $P && rm -f $P/* && cp EntryCarPlay/* $P/ && chmod 755 $P/libEntryCarPlay.so
sync
mount -o remount,ro /
md5sum $P/*
echo "installed; rebooting the head unit in 5 s"
sleep 5
reboot
