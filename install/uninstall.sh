#!/bin/sh
# ON the unit: remove entry_carplay completely (service, program, its data). Upload and run: sh uninstall.sh
set -u
systemctl stop entry-hud.service entry-carplay.service 2>/dev/null
systemctl disable entry-hud.service entry-carplay.service 2>/dev/null
grep -q ' /etc/udev/rules.d/99-ipod.rules ' /proc/mounts && umount /etc/udev/rules.d/99-ipod.rules
rm -f /run/udev/rules.d/99-zz-entry-carplay-guard.rules /run/udev/rules.d/10-entry-carplay-hold.rules
udevadm control --reload-rules 2>/dev/null
ro=0
grep -q ' / [^ ]* ro[, ]' /proc/mounts && ro=1
[ $ro = 1 ] && mount -o remount,rw /
B=/usr/local/etc/RSTM_BlackList.conf
if [ -f /var/local/data/EntryCarPlay/RSTM_BlackList.conf.orig ]; then
    cp -p /var/local/data/EntryCarPlay/RSTM_BlackList.conf.orig $B && echo "$B restored"
else
    grep -v '^entry-carplay.service/\|^entry-hud.service/' $B > /tmp/rstm.$$ && cat /tmp/rstm.$$ > $B && rm -f /tmp/rstm.$$
fi
rm -rf /opt/entry-carplay /opt/hmi/data/ro/Plugins/EntryCarPlay /etc/systemd/system/entry-carplay.service \
    /etc/systemd/system/multi-user.target.wants/entry-carplay.service \
    /etc/systemd/system/entry-hud.service /etc/systemd/system/multi-user.target.wants/entry-hud.service
sync
[ $ro = 1 ] && mount -o remount,ro /
rm -rf /var/local/data/EntryCarPlay /tmp/entry-carplay /tmp/entry-cp /tmp/entryevo-guidance-forwarder.log
systemctl daemon-reload
echo "removed; unplug and replug the iPhone"
