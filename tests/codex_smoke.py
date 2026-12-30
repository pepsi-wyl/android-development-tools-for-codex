"""Check actual plugin discovery in an isolated Codex home; no account or model call."""
import itertools
import json
import os
from pathlib import Path
import queue
import shutil
import subprocess
import threading
import time

if not os.environ.get("CODEX_HOME"):
    raise SystemExit("Use an isolated CODEX_HOME with both test plugins installed")

cli = shutil.which("codex.cmd" if os.name == "nt" else "codex") or shutil.which("codex.exe")
if not cli:
    raise SystemExit("Codex CLI not found")

# Starting outside the source checkout prevents finding its repo-scoped marketplace.
proc = subprocess.Popen(
    [cli, "app-server", "--listen", "stdio://"], cwd=Path(os.environ["CODEX_HOME"]),
    stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, encoding="utf-8",
)
lines = queue.Queue()
seq = itertools.count(1)


def receive():
    try:
        for line in proc.stdout:
            lines.put(line)
    finally:
        lines.put(None)


def request(method, params, notify=False):
    message = {"method": method, "params": params}
    if not notify:
        message["id"] = next(seq)
    print(json.dumps(message), file=proc.stdin, flush=True)
    if notify:
        return
    deadline = time.monotonic() + 60
    while True:
        line = lines.get(timeout=max(0, deadline - time.monotonic()))
        if not line:
            raise RuntimeError("Codex exited during " + method)
        reply = json.loads(line)
        if reply.get("id") == message["id"]:
            if "error" in reply:
                raise RuntimeError(str(reply["error"])[:400])
            return reply["result"]


threading.Thread(target=receive, daemon=True).start()
try:
    request("initialize", dict(clientInfo=dict(name="android-test", version="1"),
                               capabilities=dict(experimentalApi=True)))
    request("initialized", {}, notify=True)
    for server, entry in [("android-device-hub", "device_hub_show"),
                          ("android-compose-preview", "preview_state")]:
        status = request("mcpServerStatus/list", dict(serverName=server, detail="full"))
        service = next((s for s in status["data"] if s["name"] == server), None)
        if not service or service.get("pluginId") != server + "@android-development-tools":
            raise RuntimeError("Missing Codex plugin registration for " + server)
        meta = service["tools"][entry]["_meta"]
        assert {"type": "thread"} in meta["openai/ui"]["entrypoints"]
        assert any(r["uri"] == meta["ui"]["resourceUri"] for r in service["resources"])
        print(f"PASS · Codex · {server} · {entry} · thread")
finally:
    proc.stdin.close()
    try:
        proc.wait(timeout=10)
    except subprocess.TimeoutExpired:
        proc.terminate()
        proc.wait(timeout=5)
