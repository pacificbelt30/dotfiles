#!/usr/bin/env bash
# Install the latest Ghidra release (https://github.com/NationalSecurityAgency/ghidra)
# into ~/.local/share/ghidra and expose `ghidra` on PATH via ~/.local/bin.
# Also bundles third-party FunctionID databases (FIDBs) -- Trellix ARC's
# (https://github.com/advanced-threat-research/FIDBs) and threatrack's
# (https://github.com/threatrack/ghidra-fidb-repo) -- symlinked into Ghidra's
# own FunctionID data dir so they show up by default in the "Choose Active
# FidDb" / "Attach existing FidDb" dialogs, alongside Ghidra's built-in ones.
# The two sets don't overlap in filenames, so both can coexist there.
# Each is kept as a persistent git clone under $FIDB_CLONE_DIR so it can be
# updated later with a plain `git pull` (either manually or by re-running
# this script, which pulls instead of re-cloning if the clone already exists).
# Requires a JDK (21+) to actually run Ghidra; this script does not install one.
set -euo pipefail

GHIDRA_INSTALL_DIR="${GHIDRA_INSTALL_DIR:-$HOME/.local/share/ghidra}"
BIN_DIR="$HOME/.local/bin"
FIDB_DEST_DIR="$GHIDRA_INSTALL_DIR/Ghidra/Features/FunctionID/data"
FIDB_CLONE_DIR="${FIDB_CLONE_DIR:-$HOME/.local/share/ghidra-fidb}"
# name|source git repo
FIDB_SOURCES=(
  "trellix|https://github.com/advanced-threat-research/FIDBs.git"
  "threatrack|https://github.com/threatrack/ghidra-fidb-repo.git"
)

WORK_DIRS=()
cleanup() { rm -rf "${WORK_DIRS[@]}"; }
trap cleanup EXIT

set_preference() {
  local preferences_file="$1"
  local key="$2"
  local value="$3"

  sed -i "/^${key}=/d" "$preferences_file"
  printf '%s=%s\n' "$key" "$value" >> "$preferences_file"
}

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

mkdir -p "$FIDB_DEST_DIR" "$FIDB_CLONE_DIR"
for source in "${FIDB_SOURCES[@]}"; do
  name="${source%%|*}"
  url="${source#*|}"
  clone_dir="$FIDB_CLONE_DIR/$name"

  if [ -d "$clone_dir/.git" ]; then
    echo "Updating $name FIDBs in $clone_dir..."
    git -C "$clone_dir" pull --ff-only
  else
    echo "Cloning $name FunctionID databases (FIDBs) into $clone_dir..."
    git clone --depth 1 "$url" "$clone_dir"
  fi

  find "$clone_dir" -name '*.fidb' -exec ln -sf {} "$FIDB_DEST_DIR/" \;
done

APPLICATION_PROPERTIES="$GHIDRA_INSTALL_DIR/Ghidra/application.properties"
GHIDRA_VERSION=$(sed -n 's/^application.version=//p' "$APPLICATION_PROPERTIES")
GHIDRA_RELEASE=$(sed -n 's/^application.release.name=//p' "$APPLICATION_PROPERTIES")
GHIDRA_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}/ghidra"
GHIDRA_USER_SETTINGS="$GHIDRA_CONFIG_HOME/ghidra_${GHIDRA_VERSION}_${GHIDRA_RELEASE}"
PREFERENCES_FILE="$GHIDRA_USER_SETTINGS/preferences"

mkdir -p "$GHIDRA_USER_SETTINGS"
if [ ! -f "$PREFERENCES_FILE" ]; then
  printf '#User Preferences\n' > "$PREFERENCES_FILE"
fi

set_preference "$PREFERENCES_FILE" "SHOW_TIPS" "false"
set_preference "$PREFERENCES_FILE" "Theme" 'Class\:generic.theme.builtin.FlatDarkTheme'

if ! command -v java >/dev/null 2>&1; then
  echo "warning: no 'java' on PATH. Ghidra needs a JDK 21+ to run (e.g. 'sudo pacman -S jdk-openjdk' / 'sudo apt-get install openjdk-21-jdk')." >&2
fi

echo "Configured Ghidra preferences in $PREFERENCES_FILE (tips hidden, Flat Dark theme)"
echo "Done. Installed to $GHIDRA_INSTALL_DIR, launch with: ghidra"
