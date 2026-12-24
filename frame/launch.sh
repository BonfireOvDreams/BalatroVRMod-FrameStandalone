#!/bin/bash
# Balatro in VR on the Steam Frame. Two halves talk over 127.0.0.1:27801:
#   1. your Balatro with the BalatroVRBridge mod (BalatroVR.love), hidden, in native LÖVE
#   2. the VR client (BalatroInVR + .pck), Godot on SteamVR's OpenXR
# Saves and settings: save/   Logs: host.log, client.log (client.prev.log: the time before)
# Optional: settings.env, e.g. BALATRO_VR_SCALE_MAX=1.3 (sharpness, see README-FRAME.md)
D="$(dirname "$(realpath "$0")")"; cd "$D" || exit 1
unset LD_PRELOAD
[ -f settings.env ] && { set -a; . ./settings.env; set +a; }
SAVE="${BALATRO_VR_SAVE:-$D/save}"
pkill -f "^$D/love-11.5 " 2>/dev/null
SDL_VIDEODRIVER=offscreen XDG_DATA_HOME="$SAVE" "$D/love-11.5" "$D/BalatroVR.love" >"$D/host.log" 2>&1 &
HOST=$!
trap 'kill $HOST 2>/dev/null' EXIT
[ -f client.log ] && mv client.log client.prev.log
XDG_DATA_HOME="$SAVE" "$D/BalatroInVR" --xr-mode on --rendering-method mobile --rendering-driver vulkan >"$D/client.log" 2>&1
echo "client exit $?" >>"$D/client.log"
sleep 2   # let the game finish writing its save
exit 0
