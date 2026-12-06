#!/usr/bin/env bash
# reSpeaker Flex XVF3800 control-plane setup for a hermit device.
#
# Installs the xvf tool, grants the audio group USB control of the chip, and
# makes hermit's level tuning self-healing: a udev rule starts
# xvf3800-tune.service every time the board appears (boot, hot-plug, moved to
# another device), which re-applies the tuning via xvf3800-apply. The values
# themselves live only in apply.sh; see docs/xvf3800.md for why. Run as root
# on the device:
#
#   sudo bash tools/xvf3800/setup.sh
set -euo pipefail
cd "$(dirname "$0")"

apt-get install -y -qq python3-usb
install -m 0755 xvf.py /usr/local/bin/xvf
install -m 0755 apply.sh /usr/local/sbin/xvf3800-apply
install -m 0644 xvf3800-tune.service /etc/systemd/system/xvf3800-tune.service
systemctl daemon-reload

# 1) Let the audio group drive the chip without root.
# 2) Re-apply the tuning whenever the board is added (udev coldplug replays
#    add events at boot, so this covers boot and hot-plug alike).
cat > /etc/udev/rules.d/71-respeaker-xvf3800.rules <<'EOF'
SUBSYSTEM=="usb", ATTRS{idVendor}=="2886", ATTRS{idProduct}=="001a", MODE="0660", GROUP="audio"
ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="2886", ATTR{idProduct}=="001a", TAG+="systemd", ENV{SYSTEMD_WANTS}+="xvf3800-tune.service"
EOF
udevadm control --reload-rules
udevadm trigger
sleep 1

# Apply now, and also persist to chip flash so the board keeps the tuning
# even outside hermit. The service re-applies on every plug regardless, so a
# missed or failed save can no longer leave a hermit device on factory levels.
/usr/local/sbin/xvf3800-apply
xvf SAVE_CONFIGURATION --values 1

echo "xvf3800 setup complete:"
xvf VERSION
xvf PP_AGCDESIREDLEVEL
xvf PP_DTSENSITIVE
