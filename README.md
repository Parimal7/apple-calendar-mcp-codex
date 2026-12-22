# Apple Calendar and Reminders MCP for Codex

A local macOS MCP server for Apple Calendar and Reminders. This adaptation of
[Che Cheng's che-ical-mcp](https://github.com/PsychQuant/che-ical-mcp) uses
EventKit and serves tools over stdio. It adds a small Python handshake adapter
for the pinned Swift MCP SDK and server-enforced access modes. The adapter
adjusts the initial capability message and relays subsequent messages.

## Get the code

```sh
git clone https://github.com/Parimal7/apple-calendar-mcp-codex.git
cd apple-calendar-mcp-codex
```

## Build on macOS

You need macOS 14 or later, Xcode, Python 3 at `/usr/bin/python3`, and a Codex
client that supports local stdio MCP servers. Install Xcode from Apple, open it
once, and complete its first-run setup. From the repository root:

```sh
xcodebuild -version
swift --version
swift build -c release -Xswiftc -swift-version -Xswiftc 5
.build/release/CheICalMCP --version
```

If macOS selects the standalone Command Line Tools, use full Xcode for this
build without changing the system-wide selection:

```sh
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift build -c release -Xswiftc -swift-version -Xswiftc 5
```

The first build resolves and downloads Swift dependencies from `Package.resolved`.
To run the upstream and adaptation tests:

```sh
swift test -Xswiftc -swift-version -Xswiftc 5
```

## Connect to Codex

Add this to your Codex configuration, replacing the placeholder path with the
absolute path to the checkout. The adapter expects the release binary to remain
at `.build/release/CheICalMCP` inside that checkout.

```toml
[mcp_servers.apple_calendar_local]
command = "/usr/bin/python3"
args = ["/absolute/path/to/apple-calendar-mcp-codex/scripts/codex-stdio-compat.py"]
default_tools_approval_mode = "writes"

[mcp_servers.apple_calendar_local.env]
CHE_ICAL_MCP_MODE = "read-only"
CHE_ICAL_MCP_NO_BANNER = "1"
```

Restart the client, use `codex mcp list` to check configuration, and start with
a request to list calendars. macOS grants Calendar and Reminders permissions to
the process or host application. If access fails, check Privacy & Security in
System Settings. Running the binary with `--setup` in a foreground terminal
can help diagnose permissions. Verify access again through your MCP client.

| Mode | Scope |
| --- | --- |
| `read-only` (default) | Nine calendar and reminder read tools |
| `reminder-create` | Read tools plus single reminder creation |
| `read-write` | Full tool set, including editing and deletion |

The server enforces the selected mode at tool discovery and dispatch. Native
data may still sync through your calendar provider, and results shared with a
cloud-backed MCP client may enter model requests. The local build excludes
runtime self-updates.

## Attribution

This repository contains an attributed source snapshot of the Codex adaptation
of che-ical-mcp v1.18.0. The original project and contributors are credited
upstream. See the [MIT license](LICENSE).
