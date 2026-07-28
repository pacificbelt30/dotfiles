#!/usr/bin/env bash
# Install Ghidrathon (https://github.com/mandiant/Ghidrathon), the FLARE
# team's extension that embeds a real Python 3 interpreter in Ghidra (instead
# of the built-in Jython), so Ghidra scripts can `import` pwntools/unicorn/
# angr/capstone/etc. Uses a dedicated uv-managed venv (kept separate from
# lang/python/pwn) since Ghidrathon's jep dependency compiles a native
# extension against the JDK and shouldn't be coupled to the CTF venv.
#
# Requires tools/rev/install_ghidra.sh to have been run first, plus a JDK
# (>=17, already required by Ghidra itself) and a C compiler for building jep.
set -euo pipefail

GHIDRA_INSTALL_DIR="${GHIDRA_INSTALL_DIR:-$HOME/.local/share/ghidra}"
GHIDRATHON_VENV_DIR="${GHIDRATHON_VENV_DIR:-$HOME/.local/share/ghidrathon/venv}"
PYTHON_VERSION="${PYTHON_VERSION:-3.12}"

if [ ! -x "$GHIDRA_INSTALL_DIR/ghidraRun" ]; then
  echo "Ghidra not found in $GHIDRA_INSTALL_DIR. Run tools/rev/install_ghidra.sh first." >&2
  exit 1
fi

if ! command -v uv >/dev/null 2>&1; then
  echo "uv not found. Run lang/python/install_uv.sh first." >&2
  exit 1
fi

if [ -z "${JAVA_HOME:-}" ] && command -v java >/dev/null 2>&1; then
  JAVA_BIN="$(readlink -f "$(command -v java)")"
  export JAVA_HOME="${JAVA_BIN%/bin/java}"
  echo "JAVA_HOME not set; defaulting to $JAVA_HOME for this run"
fi

if ! command -v java >/dev/null 2>&1 || ! command -v cc >/dev/null 2>&1; then
  echo "warning: jep (Ghidrathon's Python<->JVM bridge) needs both a JDK (>=17) and a C compiler" >&2
  echo "         to build from source. Install missing pieces if 'uv pip install jep' fails below." >&2
fi

echo "Resolving latest Ghidrathon release..."
API_URL="https://api.github.com/repos/mandiant/Ghidrathon/releases/latest"
ASSET_URL=$(curl -fsSL "$API_URL" | grep -oE '"browser_download_url": *"[^"]*Ghidrathon[^"]*\.zip"' | grep -oE 'https://[^"]+' | head -n1)

if [ -z "$ASSET_URL" ]; then
  echo "Could not resolve a Ghidrathon download URL from $API_URL" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

echo "Downloading $ASSET_URL"
curl -fL "$ASSET_URL" -o "$WORK_DIR/ghidrathon.zip"

echo "Extracting..."
unzip -q "$WORK_DIR/ghidrathon.zip" -d "$WORK_DIR/release"
EXTENSION_ZIP=$(find "$WORK_DIR/release" -maxdepth 1 -name 'Ghidrathon-v*.zip')

if [ -x "$GHIDRATHON_VENV_DIR/bin/python" ]; then
  echo "Reusing existing Ghidrathon venv in $GHIDRATHON_VENV_DIR"
else
  echo "Creating Ghidrathon's Python venv in $GHIDRATHON_VENV_DIR..."
  uv python install "$PYTHON_VERSION"
  uv venv "$GHIDRATHON_VENV_DIR" --python "$PYTHON_VERSION"
fi

echo "Installing Ghidrathon's Python dependencies (jep) into the venv..."
uv pip install --python "$GHIDRATHON_VENV_DIR/bin/python" -r "$WORK_DIR/release/requirements.txt"

echo "Configuring Ghidrathon to use $GHIDRATHON_VENV_DIR..."
"$GHIDRATHON_VENV_DIR/bin/python" "$WORK_DIR/release/ghidrathon_configure.py" "$GHIDRA_INSTALL_DIR"

echo "Installing the Ghidrathon extension into $GHIDRA_INSTALL_DIR/Ghidra/Extensions..."
mkdir -p "$GHIDRA_INSTALL_DIR/Ghidra/Extensions"
rm -rf "$GHIDRA_INSTALL_DIR/Ghidra/Extensions/Ghidrathon"
unzip -q "$EXTENSION_ZIP" -d "$GHIDRA_INSTALL_DIR/Ghidra/Extensions"

echo "Done. In Ghidra: File > Install Extensions..., confirm Ghidrathon is checked, then restart Ghidra"
echo "so the Python 3 script type shows up in the Script Manager."
