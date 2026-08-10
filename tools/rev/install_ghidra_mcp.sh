#!/usr/bin/env bash
# Install bethington/ghidra-mcp (https://github.com/bethington/ghidra-mcp), an
# MCP server for Ghidra. Picked over the many other Ghidra MCP servers for
# functional coverage: struct/enum creation, byte patching, opt-in scripting,
# P-code emulation, live debugger integration, Ghidra Server/multi-user
# support, and cross-binary documentation transfer via function-hash
# matching -- features most alternatives lack.
#
# Two halves get built here: a Java Ghidra plugin (via Maven, using the
# project's own tools.setup build/deploy flow) that runs inside Ghidra and
# exposes an HTTP API, and a Python MCP bridge (via uv) that an MCP client
# (e.g. Claude Code) talks to and which forwards calls to that HTTP API.
#
# Requires tools/rev/install_ghidra.sh to have been run first, plus a JDK
# (21+, already required by Ghidra itself), Maven, and uv.
set -euo pipefail

GHIDRA_INSTALL_DIR="${GHIDRA_INSTALL_DIR:-$HOME/.local/share/ghidra}"
GHIDRA_MCP_DIR="${GHIDRA_MCP_DIR:-$HOME/.local/share/ghidra-mcp}"

if [ ! -x "$GHIDRA_INSTALL_DIR/ghidraRun" ]; then
  echo "Ghidra not found in $GHIDRA_INSTALL_DIR. Run tools/rev/install_ghidra.sh first." >&2
  exit 1
fi

if ! command -v java >/dev/null 2>&1; then
  echo "java not found on PATH. ghidra-mcp needs a JDK 21+ (same requirement as Ghidra itself)." >&2
  exit 1
fi

if ! command -v mvn >/dev/null 2>&1; then
  echo "Maven not found on PATH. Install it first (e.g. 'sudo pacman -S maven' / 'sudo apt-get install maven')." >&2
  exit 1
fi

if ! command -v uv >/dev/null 2>&1; then
  echo "uv not found. Run lang/python/install_uv.sh first." >&2
  exit 1
fi

if [ -d "$GHIDRA_MCP_DIR/.git" ]; then
  echo "Updating existing ghidra-mcp in $GHIDRA_MCP_DIR"
  git -C "$GHIDRA_MCP_DIR" pull --ff-only
else
  echo "Cloning ghidra-mcp into $GHIDRA_MCP_DIR"
  git clone https://github.com/bethington/ghidra-mcp.git "$GHIDRA_MCP_DIR"
fi

cd "$GHIDRA_MCP_DIR"

echo "Checking environment against $GHIDRA_INSTALL_DIR..."
python3 -m tools.setup preflight --ghidra-path "$GHIDRA_INSTALL_DIR"

echo "Installing build prerequisites..."
python3 -m tools.setup ensure-prereqs --ghidra-path "$GHIDRA_INSTALL_DIR"

echo "Building the GhidraMCP plugin..."
python3 -m tools.setup build

echo "Deploying the plugin into $GHIDRA_INSTALL_DIR..."
python3 -m tools.setup deploy --ghidra-path "$GHIDRA_INSTALL_DIR"

echo "Syncing the Python MCP bridge's dependencies (uv)..."
uv sync

cat <<EOF

Done. Remaining manual steps:

1. In Ghidra: File > Configure > Configure All Plugins, enable "GhidraMCP", then restart Ghidra.
2. With a binary open in CodeBrowser: Tools > GhidraMCP > Start MCP Server
   (listens on http://127.0.0.1:8089/ by default).
3. Register the bridge with an MCP client. For Claude Code:
     claude mcp add ghidra -- uv run --directory "$GHIDRA_MCP_DIR" bridge-mcp-ghidra
   Other MCP clients (Claude Desktop, Cursor, Cline, ...) can point at the same command.

Check the Ghidra-side plugin is reachable with:
  curl http://127.0.0.1:8089/check_connection
EOF
