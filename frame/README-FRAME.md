# Balatro in VR for the Steam Frame

Runs on the headset itself, no PC while playing: Balatro (hidden, your own copy) and the VR client, both as native
arm64 Linux programs.

You need a Steam Frame and your own **Balatro** (version 1.0.1o) installed on it from Steam. No game files are in this
download; that half is made on your headset from your copy.

## Install or update

Nothing restarts, neither Steam nor SteamVR.

1. Download `BalatroVR-Frame-<version>.AppImage` on the headset, in desktop mode.
2. Right-click it, **Properties**, **Permissions**, and allow it to run as a program. Then double-click it. After a few
   seconds it says it is ready, and you can delete the download.
3. Turn the controllers on and start **Balatro in VR** from your Steam library (Non-Steam). The very first start takes
   some seconds longer.

To update, do the same with the new version; your progress and VR settings stay.

In a terminal: `./BalatroVR-Frame-<version>.AppImage`, with `--balatro /path/to/Balatro.exe` if it can't find your
Balatro, `--dir FOLDER` for another place, or `--no-steam`.

Everything goes into `~/.local/share/BalatroVR`. It has its own Balatro profile: your normal Balatro save isn't touched.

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
the full frame rate and only lower the GPU clock in SteamOS's performance settings: 600 MHz still holds 80 fps in
Performance: Max. The Dark background needs less power
than the casino or its table.

## Problems

`BALATRO_VR_STATS=1` in `settings.env` writes frame times and battery watts to `client.log`. Attach `client.log` and
`host.log` when you report a problem.

Known: switching between the full casino and another view stutters for a moment.

## Uninstall

Remove it from Steam, then delete `~/.local/share/BalatroVR` (your VR progress is in its `save` folder).

## Build this download yourself

`python3 frame/package.py <version> --godot <godot 4.7.2>`; see the top of that file.

## Credits and licence

Built on [BalatroVRMod](https://github.com/alextreumer/BalatroVRMod) by Under the VRadar and its
[standalone Quest version](https://github.com/BaLaurent/BalatroVRMod-Standalone) by BaLaurent. GPL-3.0; the source of
this download is at https://github.com/BonfireOvDreams/BalatroVRMod-FrameStandalone (branch `steam-frame`). A fan project, not
affiliated with LocalThunk or Playstack: Balatro and its art belong to them.
It gets into Steam the way [PrimedFrame](https://github.com/simplysanatori/PrimedFrame) does.
