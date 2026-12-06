#!/usr/bin/env bash
# Apply hermit's XVF3800 tuning to the live chip. The one place these values
# live: setup.sh calls it, and xvf3800-tune.service runs it every time the
# board appears (boot, hot-plug, or moved to another device). That makes the
# tuning self-healing - it never depends on a flash save having happened, so
# a reflashed board, a new Pi, or a lost device cannot silently bring back the
# factory defaults. Rationale for each value: docs/xvf3800.md.
#
# Installed as /usr/local/sbin/xvf3800-apply. Needs the xvf tool on PATH.
set -euo pipefail
XVF="${XVF:-xvf}"

# The chip takes a moment to accept control transfers after enumeration.
for _ in $(seq 1 15); do
    "$XVF" VERSION >/dev/null 2>&1 && break
    sleep 1
done
"$XVF" VERSION >/dev/null

# Speech level: factory AGC target ~0.0045 (-47 dBFS) is far too quiet for
# wake/STT; 0.036 = -29 dBFS. hermit.toml's gains of 1.0 assume this.
"$XVF" PP_AGCONOFF --values 1
"$XVF" PP_AGCDESIREDLEVEL --values 0.036

# Doubletalk: factory 0 crushes speech over the device's own playback (wake
# only at ~10 cm with music on). 15 = best doubletalk + near-end detector.
"$XVF" PP_DTSENSITIVE --values 15

echo "xvf3800 tuning applied: $("$XVF" PP_AGCDESIREDLEVEL | tr -s ' ') / $("$XVF" PP_DTSENSITIVE | tr -s ' ')"
