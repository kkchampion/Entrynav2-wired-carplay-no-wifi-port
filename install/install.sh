#!/bin/sh
# ON the unit: install entry_carplay (our patched build) as entry-carplay.service, and the HUD forwarder as
# entry-hud.service. Files uploaded together first (/tmp/ec-inst, or /tmp/cv by car_visit.sh ROUND=13).
# / is made writable only while copying. No factory file is changed. Undo: uninstall.sh.
set -u
S=$(cd "$(dirname "$0")" && pwd)
D=/opt/entry-carplay
V=/var/local/data/EntryCarPlay
U=/etc/systemd/system/entry-carplay.service
W=/etc/systemd/system/multi-user.target.wants/entry-carplay.service
H=/etc/systemd/system/entry-hud.service
HW=/etc/systemd/system/multi-user.target.wants/entry-hud.service
cd $S || exit 1
F="entry_carplay entry-carplay-supervisor entry-carplay.service entryevo-guidance-forwarder entry-hud.service"
for f in $F; do grep "  $f$" MD5SUMS; done > /tmp/ec-md5
[ $(wc -l < /tmp/ec-md5) = 5 ] && md5sum -c /tmp/ec-md5 || { echo "upload damaged: nothing installed"; exit 1; }
[ -e $U ] && echo "note: $U already there, replaced"
systemctl stop entry-hud.service entry-carplay.service 2>/dev/null   # an update: the running program cannot be overwritten
ro=0
grep -q ' / [^ ]* ro[, ]' /proc/mounts && ro=1
[ $ro = 1 ] && { mount -o remount,rw / || { echo "/ not writable: nothing installed"; exit 1; }; }
ok=1
mkdir -p $D /etc/systemd/system/multi-user.target.wants || ok=0
cp -f entry_carplay entry-carplay-supervisor entryevo-guidance-forwarder $D/ || ok=0
chmod 755 $D/entry_carplay $D/entry-carplay-supervisor $D/entryevo-guidance-forwarder
cp -f entry-carplay.service $U && cp -f entry-hud.service $H || ok=0
chmod 644 $U $H
ln -sf $U $W && ln -sf $H $HW || ok=0
# ResetManager restarts the unit when a service fails, unless it is listed as name/0/0 (Entry Plus does the same)
B=/usr/local/etc/RSTM_BlackList.conf
mkdir -p $V
if ! grep -q '^entry-carplay.service/' $B; then
    [ -f $V/RSTM_BlackList.conf.orig ] || cp -p $B $V/RSTM_BlackList.conf.orig
    echo 'entry-carplay.service/0/0' >> $B || ok=0
    echo "added to $B (backup $V/RSTM_BlackList.conf.orig)"
fi
grep -q '^entry-hud.service/' $B || { echo 'entry-hud.service/0/0' >> $B || ok=0; }
sync
[ $ro = 1 ] && mount -o remount,ro / && echo "/ read-only again"
[ $ok = 1 ] || { echo "COPY FAILED: run uninstall.sh"; exit 1; }
mkdir -p $V/state $V/logs
[ -f $V/oem ] || echo bmw > $V/oem
systemctl daemon-reload
systemctl start entry-carplay.service entry-hud.service
sleep 2
systemctl is-enabled entry-carplay.service entry-hud.service
systemctl is-active entry-carplay.service entry-hud.service
ls -la $D $U $W $H $HW
md5sum $D/entry_carplay $D/entry-carplay-supervisor $D/entryevo-guidance-forwarder
tail -n 3 /tmp/entryevo-guidance-forwarder.log
echo "installed"
