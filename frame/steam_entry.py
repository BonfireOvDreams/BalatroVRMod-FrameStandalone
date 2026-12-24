#!/usr/bin/env python3
"""Adds a VR program to the running Steam (or updates its entry); Steam isn't restarted.

    steam_entry.py <name> <program> <icon.png>

A new entry gets the library pictures of the player's own Balatro, from Steam's cache on this headset.

Steam's own interface does it, through its debugging port on this machine: PrimedFrame's method, the connection
is its steam-cef.py (CC0), https://github.com/simplysanatori/PrimedFrame"""
import base64
import glob
import json
import os
import socket
import struct
import sys
import time
import urllib.request


# Steam's kinds of library pictures, and Balatro's files for them
PICTURES = {0: "library_600x900.jpg", 1: "library_hero.jpg", 2: "logo.png", 3: "library_header.jpg"}
CACHE = os.path.expanduser("~/.local/share/Steam/appcache/librarycache/2379780")


class Steam:
    def __init__(self):
        with urllib.request.urlopen("http://127.0.0.1:8080/json", timeout=5) as r:
            pages = json.load(r)
        url = next(p["webSocketDebuggerUrl"] for p in pages if p.get("title") == "SharedJSContext")
        host, path = url[len("ws://"):].split("/", 1)
        self.socket = socket.create_connection((host.split(":")[0], int(host.split(":")[1])), timeout=30)
        key = base64.b64encode(os.urandom(16)).decode()
        self.socket.sendall((f"GET /{path} HTTP/1.1\r\nHost: {host}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\n"
                             f"Sec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n").encode())
        head = b""
        while not head.endswith(b"\r\n\r\n"):
            head += self.read(1)
        if b" 101 " not in head.split(b"\r\n")[0]:
            raise RuntimeError("Steam refused the connection")
        self.calls = 0

    def read(self, size):
        data = b""
        while len(data) < size:
            part = self.socket.recv(size - len(data))
            if not part:
                raise RuntimeError("Steam closed the connection")
            data += part
        return data

    def message(self):
        while True:
            first, second = self.read(2)
            size = second & 0x7F
            if size == 126:
                size = struct.unpack(">H", self.read(2))[0]
            elif size == 127:
                size = struct.unpack(">Q", self.read(8))[0]
            data = self.read(size)
            if first & 15 == 1:
                return json.loads(data)
            if first & 15 == 8:
                raise RuntimeError("Steam closed the connection")

    def run(self, code):
        """Runs JavaScript in Steam's interface and returns its value."""
        self.calls += 1
        data = json.dumps({"id": self.calls, "method": "Runtime.evaluate",
                           "params": {"expression": code, "awaitPromise": True, "returnByValue": True}}).encode()
        mask = os.urandom(4)
        size = len(data)
        head = struct.pack(">BB", 0x81, 0x80 | size) if size < 126 else struct.pack(">BBH", 0x81, 0xFE, size) \
            if size < 65536 else struct.pack(">BBQ", 0x81, 0xFF, size)
        key = (mask * (size // 4 + 1))[:size]
        self.socket.sendall(head + mask + (int.from_bytes(data, "big") ^ int.from_bytes(key, "big")).to_bytes(size, "big"))
        while True:
            answer = self.message()
            if answer.get("id") == self.calls:
                result = answer.get("result", {})
                if "error" in answer or "exceptionDetails" in result:
                    raise RuntimeError(json.dumps(answer)[:500])
                return result["result"].get("value")


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    name, program, icon = sys.argv[1:]
    js = json.dumps
    steam = Steam()
    find = ("(appStore.allApps.find(a => a.display_name === %s && a.app_type === 1073741824 "
            "&& a.local_per_client_data?.clientid === '0')?.appid ?? 0)" % js(name))  # (not one streamed from a PC)
    app = steam.run(find)
    new = not app
    if new:
        app = steam.run("SteamClient.Apps.AddShortcut(%s, %s, %s, '')" % (js(name), js(program), js(os.path.dirname(program))))
    quoted = lambda path: js('"%s"' % path)
    steam.run("""(() => { const s = SteamClient.Apps; s.SetShortcutName(%d, %s); s.SetShortcutExe(%d, %s);
        s.SetShortcutStartDir(%d, %s); s.SetShortcutIsVR(%d, true); return 1; })()"""
              % (app, js(name), app, quoted(program), app, quoted(os.path.dirname(program)), app))
    for _ in range(20):
        if steam.run(find) == app:
            break
        time.sleep(0.5)
    else:
        sys.exit("Steam didn't list the new entry")
    if new: # (an entry that was there keeps the pictures it has)
        for kind, picture in PICTURES.items():
            path = next(iter(glob.glob(os.path.join(CACHE, "**", picture), recursive=True)), None)
            if path:
                with open(path, "rb") as f:
                    data = base64.b64encode(f.read()).decode()
                steam.run("SteamClient.Apps.SetCustomArtworkForApp(%d, '%s', '%s', %d)" % (app, data, path[-3:], kind))
        steam.run("SteamClient.Apps.SetShortcutIcon(%d, %s)" % (app, js(icon)))
    print("In your Steam library:", name, app)


if __name__ == "__main__":
    try:
        main()
    except (OSError, RuntimeError, StopIteration) as e:
        sys.exit(f"Steam: {e or 'its interface is not ready'}")
