#!/bin/bash
# Installs (or updates) Balatro in VR on a Steam Frame. Run it on the headset:
#   bash install.sh [--balatro /path/to/Balatro.exe] [--dir FOLDER] [--no-steam]
# It builds the game half from your own Balatro; saves and settings of an earlier version are kept.
set -euo pipefail
HERE="$(dirname "$(realpath "$0")")"
DIR="$HOME/.local/share/BalatroVR"; EXE=""; STEAM=1
while [ $# -gt 0 ]; do case "$1" in
	--balatro) EXE="${2:?--balatro needs a file}"; shift 2;;
	--dir) DIR="$(realpath -m "${2:?--dir needs a folder}")"; shift 2;;
	--no-steam) STEAM=0; shift;;
	*) sed -n '2,4p' "$0"; exit 1;;
esac; done
die() { echo "ERROR: $*" >&2; exit 1; }

[ "$(uname -m)" = aarch64 ] || die "this package is for the Steam Frame itself (arm64), this is $(uname -m)"
[ "$(id -u)" != 0 ] || die "don't run this as root"
command -v python3 >/dev/null || die "python3 is missing"
for f in files/BalatroInVR files/BalatroInVR.pck files/love-11.5 files/launch.sh host/frame/build_love.py; do
	[ -f "$HERE/$f" ] || die "$f is missing: unpack the whole download first"
done
if pgrep -f "^$DIR/(BalatroInVR|love-11.5)" >/dev/null; then die "Balatro in VR is running: close it first"; fi

if [ -z "$EXE" ]; then # every Steam library, the SD card's too
	while read -r lib; do
		f="$lib/steamapps/common/Balatro/Balatro.exe"
		[ -f "$f" ] && { EXE="$f"; break; }
	done < <({ echo "$HOME/.local/share/Steam"
		sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"$/\1/p' "$HOME/.local/share/Steam/steamapps/libraryfolders.vdf" 2>/dev/null || true; })
fi
[ -n "$EXE" ] || die "Balatro isn't installed on this headset. Install it from Steam, or: bash install.sh --balatro /path/to/Balatro.exe"
[ -f "$EXE" ] || die "$EXE doesn't exist"
echo "Balatro: $EXE"

mkdir -p "$DIR"
python3 "$HERE/host/frame/build_love.py" "$EXE" "$DIR/BalatroVR.love"
for f in BalatroInVR BalatroInVR.pck love-11.5 launch.sh; do
	cp "$HERE/files/$f" "$DIR/$f.part"; mv "$DIR/$f.part" "$DIR/$f"
done
cp "$HERE/files/icon.png" "$DIR/"
chmod +x "$DIR/BalatroInVR" "$DIR/love-11.5" "$DIR/launch.sh"
missing="$(ldd "$DIR/love-11.5" "$DIR/BalatroInVR" | grep 'not found' | sort -u || true)"
[ -z "$missing" ] || die "this SteamOS version lacks libraries the game needs:"$'\n'"$missing"

ENTRY="$HOME/.local/share/applications/balatro-in-vr.desktop"
if [ "$STEAM" = 1 ]; then
	NEW=1; [ -f "$ENTRY" ] && NEW=0
	mkdir -p "$(dirname "$ENTRY")"
	printf '[Desktop Entry]\nType=Application\nName=Balatro in VR\nExec="%s/launch.sh"\nIcon=%s/icon.png\nCategories=Game;\n' "$DIR" "$DIR" > "$ENTRY"
	chmod +x "$ENTRY"
	if [ "$NEW" = 1 ] && command -v steamos-add-to-steam >/dev/null && steamos-add-to-steam "$ENTRY" >/dev/null 2>&1; then
		echo "Added to your Steam library as \"Balatro in VR\" (under Non-Steam)."
	elif [ "$NEW" = 1 ]; then
		echo "Couldn't add it to Steam by itself. In Steam: Add a Non-Steam Game -> Balatro in VR."
	fi
fi
echo "Done: $DIR"
echo "BalatroVR.love in there contains your copy of Balatro: never share it."
