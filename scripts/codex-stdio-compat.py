#!/usr/bin/env python3
"""Bridge Codex's optional initialize capability to Swift MCP SDK 0.12.

The pinned SDK decodes client experimental capabilities as string values,
while Codex sends an object value. This adapter removes that optional field
from the first initialize message and passes all later traffic unchanged.
"""

import json
import os
from pathlib import Path
import subprocess
import sys
import threading


SERVER = Path(__file__).resolve().parents[1] / ".build/release/CheICalMCP"
child = subprocess.Popen(
    [str(SERVER)],
    stdin=subprocess.PIPE,
    stdout=subprocess.PIPE,
    stderr=subprocess.PIPE,
    env=os.environ.copy(),
)


def forward_input():
    first_initialize_seen = False
    try:
        for line in sys.stdin.buffer:
            if not first_initialize_seen:
                try:
                    message = json.loads(line)
                except (ValueError, UnicodeDecodeError):
                    message = None
                if isinstance(message, dict) and message.get("method") == "initialize":
                    first_initialize_seen = True
                    params = message.get("params")
                    capabilities = params.get("capabilities") if isinstance(params, dict) else None
                    if isinstance(capabilities, dict) and "experimental" in capabilities:
                        capabilities.pop("experimental")
                        line = json.dumps(message, separators=(",", ":")).encode() + b"\n"
            child.stdin.write(line)
            child.stdin.flush()
    except BrokenPipeError:
        pass
    finally:
        child.stdin.close()


def forward_output(source, destination):
    while chunk := os.read(source.fileno(), 65536):
        destination.write(chunk)
        destination.flush()


threads = [
    threading.Thread(target=forward_input, daemon=True),
    threading.Thread(target=forward_output, args=(child.stdout, sys.stdout.buffer)),
    threading.Thread(target=forward_output, args=(child.stderr, sys.stderr.buffer)),
]
for thread in threads:
    thread.start()
status = child.wait()
for thread in threads[1:]:
    thread.join()
sys.exit(status)
