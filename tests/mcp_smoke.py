"""Optional stdlib test. Use --emulator emulator-5554 to check video without saving frames."""
import argparse
import base64
import itertools
import json
import os
from pathlib import Path
import re
import struct
import subprocess
import time
import queue
import threading

parser = argparse.ArgumentParser()
parser.add_argument("--component", choices=["device-hub", "compose-preview"], default="device-hub")
parser.add_argument("--plugin", type=Path)
parser.add_argument("--project-dir", type=Path)
parser.add_argument("--reference", default="gradle://.?:app@debug")
parser.add_argument("--fqn")
parser.add_argument("--emulator", type=lambda s: s if re.fullmatch(r"emulator-\d+", s)
                    else parser.error("Only an emulator serial is allowed"))
options = parser.parse_args()
name = "android-" + options.component
preview = options.component == "compose-preview"
if options.emulator and preview:
    parser.error("Compose Preview does not take an emulator")
if bool(options.project_dir) != bool(options.fqn) or (options.fqn and not preview):
    parser.error("--project-dir and --fqn require each other and --component compose-preview")
options.plugin = options.plugin or Path(__file__).resolve().parents[1] / "plugins" / name
server = json.loads((options.plugin / ".mcp.json").read_text())["mcpServers"][name]
seq = itertools.count(1)
proc = subprocess.Popen([server["command"], *server["args"]], cwd=options.plugin / server["cwd"],
                        stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, encoding="utf-8")
lines = queue.Queue()


def read_stdout():
    try:
        for line in proc.stdout:
            lines.put(line)
    finally:
        lines.put(None)


threading.Thread(target=read_stdout, daemon=True).start()
deadline = time.monotonic() + (360 if options.project_dir else 60)


def rpc(method, params, notify=False):
    request = dict(jsonrpc="2.0", method=method, params=params)
    if not notify:
        request["id"] = next(seq)
    proc.stdin.write(json.dumps(request) + "\n")
    proc.stdin.flush()
    if notify:
        return
    while True:
        try:
            line = lines.get(timeout=max(0, deadline - time.monotonic()))
        except queue.Empty as exc:
            raise TimeoutError(f"MCP timeout: {method}") from exc
        if line is None:
            raise RuntimeError("MCP server exited before it replied")
        message = json.loads(line)  # reject installer progress on the protocol channel
        if message.get("id") == request["id"]:
            if "error" in message or message["result"].get("isError"):
                raise RuntimeError(f"{method} failed: {str(message.get('error') or message['result'].get('content'))[:500]}")
            return message["result"]


def mirror(action, **kwargs):
    return rpc("tools/call", {"name": "device_mirror",
                              "arguments": {"action": action, **kwargs}})["structuredContent"]


def check_video(serial):
    session = mirror("open")["session"]
    try:
        connect = json.dumps(dict(type="connect", serial=serial, codec="avc"))
        mirror("send", session=session, messages=[connect])
        end = time.monotonic() + 15
        while time.monotonic() < end:
            for message in mirror("poll", session=session, wait_ms=1000).get("messages", []):
                if "video" not in message:
                    continue
                # Device Hub uses a 44-byte little-endian header. PTS 0 is codec config.
                data = base64.b64decode(message["video"], validate=True)
                width, height = struct.unpack_from("<ii", data, 4)
                pts, size = struct.unpack_from("<qi", data, 32)
                if pts and width > 0 and height > 0 and 0 < size <= len(data) - 44:
                    print(f"PASS · {serial} · {width}×{height} · {size} bytes")
                    return
        raise TimeoutError("No video frame")
    finally:
        rpc("tools/call", dict(name="device_mirror", arguments=dict(action="close", session=session)))


def check_render():
    arguments = dict(project_dir=os.fspath(options.project_dir.resolve()), reference=options.reference,
                     fqns=[options.fqn], build_args=["--no-configuration-cache"])
    result = rpc("tools/call", dict(name="preview_render", arguments=arguments))["structuredContent"]
    while True:
        if result.get("error"):
            raise RuntimeError(str(result["error"])[:700])
        item = next((p for p in result["previews"] if p["fqn"] == options.fqn), None)
        if not item or item.get("error"):
            raise RuntimeError(str(item or "Requested preview missing")[:700])
        if item["status"] == "completed" and item.get("images"):
            image = Path(item["images"][0]["path"])
            with image.open("rb") as data:
                if data.read(8) != b"\x89PNG\r\n\x1a\n":
                    raise RuntimeError("Preview did not return a PNG")
            print(f"PASS · {item['fqn']} · {item['status']} · PNG {image.stat().st_size} bytes")
            return
        if item["status"] not in {"queued", "rendering", "building"}:
            raise RuntimeError(f"Unexpected preview state: {item['status']}")
        time.sleep(1)
        result = rpc("tools/call", dict(name="preview_state", arguments={}))["structuredContent"]


try:
    rpc("initialize", dict(protocolVersion="2025-11-25",
                           capabilities={"extensions": {"io.modelcontextprotocol/ui": {
                               "mimeTypes": ["text/html;profile=mcp-app"]}}},
                           clientInfo={"name": "device-hub-test", "version": "1"}))
    rpc("notifications/initialized", {}, notify=True)
    tools = {t["name"]: t for t in rpc("tools/list", {})["tools"]}
    entry = "preview_state" if preview else "device_hub_show"
    meta = tools[entry]["_meta"]
    assert {"type": "thread"} in meta["openai/ui"]["entrypoints"]
    resource = rpc("resources/read", {"uri": meta["ui"]["resourceUri"]})["contents"][0]
    assert resource["mimeType"] == "text/html;profile=mcp-app"
    assert ("preview_api" if preview else "device_mirror") in resource["text"]
    result = rpc("tools/call", dict(name=entry, arguments={}))["structuredContent"]
    key = "previews" if preview else "devices"
    print(f"PASS · {name} · thread · {len(resource['text'])} HTML characters · {len(result[key])} {key}")
    if options.project_dir:
        check_render()
    if options.emulator:
        check_video(options.emulator)
finally:
    proc.stdin.close()
    try:
        proc.wait(timeout=5)
    except subprocess.TimeoutExpired:
        proc.terminate()
        proc.wait(timeout=5)
