#!/usr/bin/env python3
"""Builds Release/BalatroVR-Frame-<version>.tar.gz, the download for the Steam Frame. Runs anywhere with Python 3
and Godot 4.7.2; nothing of Balatro goes in (install.sh builds that half on the headset from the player's own copy).

    frame/package.py <version> --godot <godot 4.7.2 (console) executable> [--template <linux_release.arm64>]

Without --template, that one file is fetched from Godot's official export templates. LÖVE is Debian's arm64 build."""
import argparse
import hashlib
import io
import os
import subprocess
import sys
import tarfile
import urllib.request
import zipfile

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
WORK = os.path.join(ROOT, "frame", ".work")
TEMPLATES = "https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz"
LOVE_DEB = "https://deb.debian.org/debian/pool/main/l/love/love_11.5-4_arm64.deb"
LOVE_SHA256 = "6ff91219f82511b812c5a95e674e5dbf28c823ea33330377cb98ebc66a3f4106"
GODOT_LICENSE = "https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/{}"
FORBIDDEN = ("balatro.exe", "balatrovr.love", ".jkr", "vr_layout.cfg")


class Remote(io.RawIOBase):
    """A file on the web, read in pieces (the template archive is over 1 GB, one member is needed)."""

    def __init__(self, url):
        with urllib.request.urlopen(urllib.request.Request(url, method="HEAD")) as r:
            self.url, self.size = r.url, int(r.headers["Content-Length"])
        self.at = 0

    def readable(self):
        return True

    def seekable(self):
        return True

    def tell(self):
        return self.at

    def seek(self, offset, whence=0):
        self.at = offset + (0, self.at, self.size)[whence]
        return self.at

    def readinto(self, buffer):
        end = min(self.size, self.at + len(buffer))
        if end <= self.at:
            return 0
        request = urllib.request.Request(self.url, headers={"Range": f"bytes={self.at}-{end - 1}"})
        with urllib.request.urlopen(request) as r:
            data = r.read()
        buffer[:len(data)] = data
        self.at += len(data)
        return len(data)


def cached(name, make):
    path = os.path.join(WORK, name)
    if not os.path.exists(path):
        os.makedirs(WORK, exist_ok=True)
        data = make()
        with open(path + ".part", "wb") as f:
            f.write(data)
        os.replace(path + ".part", path)
    with open(path, "rb") as f:
        return f.read()


def fetch(url):
    print("Fetching", url)
    with urllib.request.urlopen(url) as r:
        return r.read()


def fetch_template():
    print("Fetching Godot's arm64 template")
    with zipfile.ZipFile(io.BufferedReader(Remote(TEMPLATES), 8 << 20)) as z:
        return z.read("templates/linux_release.arm64")


def love_files():
    deb = cached("love.deb", lambda: fetch(LOVE_DEB))
    if hashlib.sha256(deb).hexdigest() != LOVE_SHA256:
        sys.exit("love.deb: wrong checksum")
    at = 8
    while at < len(deb): # an ar archive: 60 byte headers, members padded to even sizes
        name, size = deb[at:at + 16].decode().strip(" /"), int(deb[at + 48:at + 58])
        if name.startswith("data.tar"):
            with tarfile.open(fileobj=io.BytesIO(deb[at + 60:at + 60 + size])) as t:
                return (t.extractfile("./usr/bin/love-11.5").read(), t.extractfile("./usr/share/doc/love/copyright").read())
        at += 60 + size + size % 2
    sys.exit("love.deb: no data in it")


def export_client(godot):
    pck = os.path.join(WORK, "BalatroInVR.pck")
    base = [godot, "--headless", "--xr-mode", "off", "--path", os.path.join(ROOT, "client")]
    os.makedirs(WORK, exist_ok=True)
    if os.path.exists(pck):
        os.remove(pck)
    subprocess.run(base + ["--import"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    r = subprocess.run(base + ["--export-pack", "Frame", pck], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if not os.path.exists(pck) or "SCRIPT ERROR" in r.stdout + r.stderr:
        sys.exit("The client's export failed:\n" + r.stdout + r.stderr)
    with open(pck, "rb") as f:
        return f.read()


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("version")
    ap.add_argument("--godot", required=True)
    ap.add_argument("--template")
    args = ap.parse_args()

    def repo(path):
        with open(os.path.join(ROOT, path), "rb") as f:
            return f.read()

    if args.template:
        with open(args.template, "rb") as f:
            engine = f.read()
    else:
        engine = cached("linux_release.arm64", fetch_template)
    love, love_licence = love_files()
    text = lambda path: repo(path).replace(b"\r\n", b"\n")  # (a Windows checkout may have changed the line ends)
    files = {
        "install.sh": text("frame/install.sh"),
        "README.md": text("frame/README-FRAME.md"),
        "LICENSE": text("LICENSE"),
        "licenses/love.txt": love_licence,
        "licenses/godot.txt": cached("godot-license.txt", lambda: fetch(GODOT_LICENSE.format("LICENSE.txt"))),
        "licenses/godot-third-party.txt": cached("godot-copyright.txt", lambda: fetch(GODOT_LICENSE.format("COPYRIGHT.txt"))),
        "files/BalatroInVR": engine,
        "files/BalatroInVR.pck": export_client(args.godot),
        "files/love-11.5": love,
        "files/launch.sh": text("frame/launch.sh"),
        "files/icon.png": repo("client/icon.png"),
        "host/frame/build_love.py": text("frame/build_love.py"),
        "host/quest/host/build_host.py": text("quest/host/build_host.py"),
        "host/BalatroMod/BalatroVRBridge/BalatroVRBridge.lua": text("BalatroMod/BalatroVRBridge/BalatroVRBridge.lua"),
    }
    for name in files:
        if name.lower().endswith(FORBIDDEN):
            sys.exit(f"{name} must never be shared")
    top = f"BalatroVR-Frame-{args.version}"
    os.makedirs(os.path.join(ROOT, "Release"), exist_ok=True)
    out = os.path.join(ROOT, "Release", top + ".tar.gz")
    with tarfile.open(out, "w:gz") as t:
        for name, data in files.items():
            info = tarfile.TarInfo(f"{top}/{name}")
            info.size = len(data)
            info.mode = 0o755 if name in ("install.sh", "files/BalatroInVR", "files/love-11.5", "files/launch.sh") else 0o644
            t.addfile(info, io.BytesIO(data))
    print(f"{out}: {os.path.getsize(out) / 1e6:.0f} MB")


if __name__ == "__main__":
    main()
