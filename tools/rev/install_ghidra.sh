#!/usr/bin/env bash
# Install the latest Ghidra release (https://github.com/NationalSecurityAgency/ghidra)
# into ~/.local/share/ghidra and expose `ghidra` on PATH via ~/.local/bin.
# Also bundles third-party FunctionID databases (FIDBs) -- Trellix ARC's
# (https://github.com/advanced-threat-research/FIDBs) and threatrack's
# (https://github.com/threatrack/ghidra-fidb-repo) -- into Ghidra's own
# FunctionID data dir so they show up by default in the "Choose Active FidDb"
# / "Attach existing FidDb" dialogs, alongside Ghidra's built-in ones. The two
# sets don't overlap in filenames, so both can coexist there.
# Requires a JDK (21+) to actually run Ghidra; this script does not install one.
set -euo pipefail

GHIDRA_INSTALL_DIR="${GHIDRA_INSTALL_DIR:-$HOME/.local/share/ghidra}"
BIN_DIR="$HOME/.local/bin"
FIDB_DEST_DIR="$GHIDRA_INSTALL_DIR/Ghidra/Features/FunctionID/data"
# name|source archive tarball
FIDB_SOURCES=(
  "trellix|https://github.com/advanced-threat-research/FIDBs/archive/refs/heads/master.tar.gz"
  "threatrack|https://github.com/threatrack/ghidra-fidb-repo/archive/refs/heads/master.tar.gz"
)

WORK_DIRS=()
cleanup() { rm -rf "${WORK_DIRS[@]}"; }
trap cleanup EXIT

if [ -x "$GHIDRA_INSTALL_DIR/ghidraRun" ]; then
  echo "Ghidra is already installed in $GHIDRA_INSTALL_DIR"
else
  echo "Resolving latest Ghidra release..."
  API_URL="https://api.github.com/repos/NationalSecurityAgency/ghidra/releases/latest"
  ASSET_URL=$(curl -fsSL "$API_URL" | grep -oE '"browser_download_url": *"[^"]+_PUBLIC_[^"]+\.zip"' | grep -oE 'https://[^"]+' | head -n1)

  if [ -z "$ASSET_URL" ]; then
    echo "Could not resolve a Ghidra download URL from $API_URL" >&2
    exit 1
  fi

  WORK_DIR="$(mktemp -d)"
  WORK_DIRS+=("$WORK_DIR")

  echo "Downloading $ASSET_URL"
  curl -fL "$ASSET_URL" -o "$WORK_DIR/ghidra.zip"

  echo "Extracting..."
  unzip -q "$WORK_DIR/ghidra.zip" -d "$WORK_DIR/extracted"
  EXTRACTED_DIR=$(find "$WORK_DIR/extracted" -maxdepth 1 -type d -name 'ghidra_*')

  mkdir -p "$(dirname "$GHIDRA_INSTALL_DIR")"
  rm -rf "$GHIDRA_INSTALL_DIR"
  mv "$EXTRACTED_DIR" "$GHIDRA_INSTALL_DIR"
fi

mkdir -p "$BIN_DIR"
ln -snf "$GHIDRA_INSTALL_DIR/ghidraRun" "$BIN_DIR/ghidra"

mkdir -p "$FIDB_DEST_DIR"
for source in "${FIDB_SOURCES[@]}"; do
  name="${source%%|*}"
  url="${source#*|}"
  marker="$FIDB_DEST_DIR/.fidb-source-$name"

  if [ -f "$marker" ]; then
    echo "$name FIDBs are already installed in $FIDB_DEST_DIR"
    continue
  fi

  echo "Fetching $name FunctionID databases (FIDBs)..."
  FIDB_WORK_DIR="$(mktemp -d)"
  WORK_DIRS+=("$FIDB_WORK_DIR")
  curl -fL "$url" -o "$FIDB_WORK_DIR/fidbs.tar.gz"
  tar -xzf "$FIDB_WORK_DIR/fidbs.tar.gz" -C "$FIDB_WORK_DIR"
  find "$FIDB_WORK_DIR" -name '*.fidb' -exec cp -f {} "$FIDB_DEST_DIR/" \;
  touch "$marker"
done

if ! command -v java >/dev/null 2>&1; then
  echo "warning: no 'java' on PATH. Ghidra needs a JDK 21+ to run (e.g. 'sudo pacman -S jdk-openjdk' / 'sudo apt-get install openjdk-21-jdk')." >&2
fi

echo "Done. Installed to $GHIDRA_INSTALL_DIR, launch with: ghidra"
