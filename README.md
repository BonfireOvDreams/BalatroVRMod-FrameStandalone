# Balatro in VR for the Steam Frame

Play [Balatro](https://www.playbalatro.com/) in virtual reality on the Steam Frame, with no PC while playing. Balatro runs hidden on the headset, from your own copy of the game; a small mod (**BalatroVRBridge**) sends the whole game to a VR client built with Godot, which shows it around you in a virtual casino:

- your cards in your hand – grab them, play them on the stake chip, throw them over your shoulder to discard
- jokers as 3D models on the table, booster packs to tear open, a reroll machine with a lever
- a shop counter where you grab what you buy, a real Wheel of Fortune, boss blinds that change the room
- a score tower and chip mountains that grow with your run
- the casino table as the main menu, Solatro – a solo card game on the table – and VR achievements

Showcase trailer of the original mod: https://youtu.be/jdWvll1mY_0

## Install

You need a Steam Frame and your own **Balatro** (version 1.0.1o) installed on it from Steam. **No game files from Balatro are included here**; that part is made on your headset from your copy.

1. On the headset, in desktop mode, download the AppImage from [Releases](https://github.com/BonfireOvDreams/BalatroVRMod-FrameStandalone/releases).
2. Right-click it, **Properties**, **Permissions**, and allow it to run as a program. Then double-click it.
3. Turn the controllers on and start **Balatro in VR** from your Steam library (Non-Steam).

Steam and SteamVR don't restart, and your normal Balatro save isn't touched. To update, do the same with the new version.

**[The Frame guide](frame/README-FRAME.md)** has the rest: settings, sharpness, battery use, known problems and uninstalling.

## Reporting bugs

Open an [issue](https://github.com/BonfireOvDreams/BalatroVRMod-FrameStandalone/issues) here, not with the original mod, and attach `client.log` and `host.log` from `~/.local/share/BalatroVR`. Never attach `BalatroVR.love`: it contains your copy of the game.

## Build it yourself

`python3 frame/package.py <version> --godot <godot 4.7.2>` makes the AppImage; the top of that file says what it needs.

- `client/` – the Godot 4.7 VR client (see `client/README.md` for all controls and features)
- `BalatroMod/` – the Balatro mod
- `frame/` – the Steam Frame setup and packaging
- `quest/` – from the version this is built on; the Frame setup uses its `host/build_host.py` to add the mod to Balatro
- `Docs/` – the protocol between mod and client, architecture notes

Running Godot without a headset (scripts, imports, test renders): always pass `--xr-mode off`, otherwise OpenXR fails and Godot shows a "headset missing" message that blocks the run.

## Credits and license

The VR mod is by [Under the VRadar](https://www.youtube.com/@UnderTheVRadar) ([original, for PC VR](https://github.com/alextreumer/BalatroVRMod)). The standalone version this is built on is by [BaLaurent](https://github.com/BaLaurent/BalatroVRMod-Standalone); go there for Meta Quest. The Steam Frame version is by BonfireOvDreams, written with Claude.

GPL-3.0 – see [LICENSE](LICENSE). Fan project, not affiliated with LocalThunk or Playstack: Balatro and its art belong to them and are not covered by this license.
