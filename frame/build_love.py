#!/usr/bin/env python3
"""Builds BalatroVR.love from your own Balatro.exe (1.0.1o): the game with the BalatroVRBridge mod, for native
LÖVE on the Steam Frame. The patches are the Quest host's (quest/host/build_host.py) plus a few for the Frame.
The result contains your copy of Balatro: never share it.

    build_love.py <Balatro.exe> <BalatroVR.love>"""
import os
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(HERE, "..", "quest", "host"))
import build_host as quest  # noqa: E402


def edit(files, name, *changes):
    text = files[name].decode("utf-8").replace("\r\n", "\n")
    for old, new in changes:
        text = quest.patch(text, old, new, name=name)
    files[name] = text.encode("utf-8")


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    exe, out = sys.argv[1:]
    if not zipfile.is_zipfile(exe):
        sys.exit(f"{exe}: not Balatro's game file")
    files = quest.read_game(exe)
    quest.patch_game(files)
    edit(files, "globals.lua", ("getOS() == 'Android'", "getOS() == 'Linux'"))
    edit(files, "BalatroVRBridge.lua",
         ('love.system.getOS() == "Android"', 'love.system.getOS() == "Linux"'),
         ('love.system.openURL("balatrovr-host://launch-client")', 'log("host running")'))
    # Balatro's own window is never seen. Its draw code still has to run (it also sorts out what lies on top
    # of what), but 15 times a second and into a single pixel is enough: next to no work for the GPU.
    edit(files, "main.lua",
         ("\t\tif love.graphics and love.graphics.isActive() then\n",
          "\t\tVR_DRAW_TICK = ((VR_DRAW_TICK or 0) + 1) % 4\n"
          "\t\tif VR_DRAW_TICK == 0 and love.graphics and love.graphics.isActive() then\n"
          "\t\t\tlove.graphics.setScissor(0, 0, 1, 1)\n"))
    # its own save folder, apart from a normal Balatro's
    edit(files, "conf.lua", ("t.title = 'Balatro'", "t.title = 'Balatro'\n\tt.identity = 'BalatroVR'"))
    with zipfile.ZipFile(out + ".part", "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in files.items():
            z.writestr(name, data)
    os.replace(out + ".part", out)
    print("Built", out)


if __name__ == "__main__":
    main()
