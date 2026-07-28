#!/usr/bin/env bash
# Install GhidraFindcrypt (https://github.com/antoniovazquezblanco/GhidraFindcrypt),
# a Ghidra Auto Analysis module that scans a binary for known cryptographic
# constants (AES/DES/RC4/SHA/CRC tables, IVs, ...) and labels/comments them.
# Requires tools/rev/install_ghidra.sh to have been run first. Release builds
# are published per exact Ghidra version, so this resolves the installed
# Ghidra's version (from application.properties) and grabs the matching asset.
set -euo pipefail

GHIDRA_INSTALL_DIR="${GHIDRA_INSTALL_DIR:-$HOME/.local/share/ghidra}"

if [ ! -x "$GHIDRA_INSTALL_DIR/ghidraRun" ]; then
  echo "Ghidra not found in $GHIDRA_INSTALL_DIR. Run tools/rev/install_ghidra.sh first." >&2
  exit 1
fi

APP_PROPS="$GHIDRA_INSTALL_DIR/Ghidra/application.properties"
GHIDRA_VERSION=$(grep '^application.version=' "$APP_PROPS" | cut -d= -f2)
if [ -z "$GHIDRA_VERSION" ]; then
  echo "Could not determine the installed Ghidra version from $APP_PROPS" >&2
  exit 1
fi

echo "Resolving GhidraFindcrypt release for Ghidra $GHIDRA_VERSION..."
API_URL="https://api.github.com/repos/antoniovazquezblanco/GhidraFindcrypt/releases/latest"
ASSET_URL=$(curl -fsSL "$API_URL" | grep -oE '"browser_download_url": *"[^"]*ghidra_'"$GHIDRA_VERSION"'_PUBLIC[^"]*\.zip"' | grep -oE 'https://[^"]+' | head -n1)

if [ -z "$ASSET_URL" ]; then
  echo "Could not find a GhidraFindcrypt build for Ghidra $GHIDRA_VERSION from $API_URL" >&2
  echo "Check https://github.com/antoniovazquezblanco/GhidraFindcrypt/releases for a matching build." >&2
  exit 1
fi

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

echo "Downloading $ASSET_URL"
curl -fL "$ASSET_URL" -o "$WORK_DIR/findcrypt.zip"

echo "Installing into $GHIDRA_INSTALL_DIR/Ghidra/Extensions..."
mkdir -p "$GHIDRA_INSTALL_DIR/Ghidra/Extensions"
rm -rf "$GHIDRA_INSTALL_DIR/Ghidra/Extensions/GhidraFindcrypt"
unzip -q "$WORK_DIR/findcrypt.zip" -d "$GHIDRA_INSTALL_DIR/Ghidra/Extensions"

echo "Done. In Ghidra: File > Install Extensions..., confirm GhidraFindcrypt is checked, then restart Ghidra."
echo "It then runs automatically as the 'Find Crypt' Auto Analysis module (re-run via Analysis > Find Crypt if needed)."
