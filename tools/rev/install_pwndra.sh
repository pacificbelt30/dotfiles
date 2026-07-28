#!/usr/bin/env bash
# Install pwndra (https://github.com/0xb0bb/pwndra), a collection of pwn/CTF
# Ghidra scripts: known-constant replacement, syscall annotation, char-view
# conversion, and jumping straight to main() on load, across 13 architectures
# (x86/amd64, arm/aarch64, mips, powerpc, sparc, sh, hppa, m68k, ...).
# These are plain Jython scripts (Ghidra's built-in "Python" script type), not
# a compiled extension, so there's nothing to install into Ghidra itself --
# just point Ghidra's Script Manager at the cloned scripts/ directory (see the
# final message below). Kept as a persistent git clone so it can be updated
# later with a plain `git pull`, same as tools/rev/install_pwndbg.sh.
set -euo pipefail

PWNDRA_DIR="${PWNDRA_DIR:-$HOME/.local/share/pwndra}"

if [ -d "$PWNDRA_DIR/.git" ]; then
  echo "Updating existing pwndra in $PWNDRA_DIR"
  git -C "$PWNDRA_DIR" pull --ff-only
else
  echo "Cloning pwndra into $PWNDRA_DIR"
  git clone https://github.com/0xb0bb/pwndra "$PWNDRA_DIR"
fi

echo "Done. In Ghidra: Window > Script Manager > Script Directories (folder icon in the top-right) > add:"
echo "  $PWNDRA_DIR/scripts"
echo "Then tick 'In Tool' next to the scripts you want available under Analysis > Pwn (with keyboard shortcuts)."
