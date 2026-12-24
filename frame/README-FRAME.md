# Balatro in VR for the Steam Frame

Runs on the headset itself, no PC while playing: Balatro (hidden, your own copy) and the VR client, both as native
arm64 Linux programs.

You need a Steam Frame and your own **Balatro** (version 1.0.1o) installed on it from Steam. No game files are in this
download; the installer builds that half from your copy.

## Install or update

1. Close Balatro in VR if it is running.
2. In the headset's desktop mode, unpack the download, open a terminal in the unpacked folder and run:
   ```
   bash install.sh
   ```
   Balatro somewhere else? `bash install.sh --balatro /path/to/Balatro.exe`
3. Start **Balatro in VR** from your Steam library (Non-Steam). Turn the controllers on first.

Everything goes into `~/.local/share/BalatroVR`. It has its own Balatro profile: your normal Balatro save isn't touched.
An update keeps your progress and VR settings.

**`BalatroVR.love` in that folder contains your copy of Balatro: never share it.**

## What is different from the Quest version

- **Background: Swirl** (VR menu): the game's paint swirl all around you, in the colours the game has at the moment.
- **Performance: Max** (VR menu): the casino reduced to its card table, with the swirl in the distance.
- Sharper text, and a sharpness for each background that the Frame can draw at 80 Hz.
- Fewer stars when you use a Planet card.

## Settings

Set the refresh rate in the game's own settings in Steam. The mod was tuned at 80 Hz.

Sharpness, in a file `settings.env` in the install folder (1.0 is the headset's default):

```
BALATRO_VR_SCALE=1.0
BALATRO_VR_SCALE_MAX=1.2
BALATRO_VR_SCALE_LIGHT=1.8
```

In that order: the full casino, Performance: Max, the other backgrounds. Lower is lighter on the battery.

## Battery

Measured in play with Performance: Max, whole headset:

| SteamOS profile | Frame rate | GPU limit | Power |
|---|---|---|---|
| Performance | 80 fps (80 Hz) | 903 MHz | about 15 W |
| Playtime | 36 fps (72 Hz) | 629 MHz | about 11 W |

Playtime runs the game at half rate: about a quarter less power, but cards and hands move less smoothly. In between, keep
the full frame rate and only lower the GPU clock in SteamOS's performance settings. The Dark background needs less power
than the casino or its table.

## Problems

`BALATRO_VR_STATS=1` in `settings.env` writes frame times and battery watts to `client.log`. Attach `client.log` and
`host.log` when you report a problem.

Known: switching between the full casino and another view stutters for a moment.

## Uninstall

Remove it from Steam, then delete `~/.local/share/BalatroVR` (your VR progress is in its `save` folder) and
`~/.local/share/applications/balatro-in-vr.desktop`.

## Build this download yourself

`python3 frame/package.py <version> --godot <godot 4.7.2>`; see the top of that file.

## Credits and licence

Built on [BalatroVRMod](https://github.com/alextreumer/BalatroVRMod) by Under the VRadar and its
[standalone Quest version](https://github.com/BaLaurent/BalatroVRMod-Standalone) by BaLaurent. GPL-3.0; the source of
this download is at https://github.com/BonfireOvDreams/BalatroVRMod-Standalone (branch `steam-frame`). A fan project, not
affiliated with LocalThunk or Playstack: Balatro and its art belong to them.
