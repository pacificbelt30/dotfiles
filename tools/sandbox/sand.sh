#!/usr/bin/env bash
# sand: thin wrapper around `codex-dock run` (pacificbelt30/sandbox-codex, see
# tools/sandbox/install_codex_dock.sh) that builds this repo's sandbox image
# (./Dockerfile) if needed and runs it as a disposable container, with the
# current directory mounted at /workspace.
#
# The host's default shell ($SHELL) is preserved (bash or zsh; anything else
# falls back to bash, since codex-dock's --shell-type only supports those two),
# and the dotfiles zsh/starship config is bind-mounted read-only at runtime
# (via --mount) instead of being baked into the image, so config edits apply
# without a rebuild.
#
# Usage:
#   sand                          # build the image (first run only) and enter an interactive shell
#   sand <command...>             # run a command non-interactively and exit (codex-dock run --exec)
#   sand --agent claude --task "…"  [--approval-mode full-auto] [--detach]
#                                  # any codex-dock run flag is forwarded as-is when the
#                                  # first argument starts with "-" (e.g. --agent/--task/
#                                  # --approval-mode/--detach; see `codex-dock run --help`)
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="${DOTFILES_DIR:-$(cd "$SCRIPT_DIR/../.." && pwd)}"

if ! command -v codex-dock >/dev/null 2>&1; then
  echo "codex-dock not found on PATH. Run tools/sandbox/install_codex_dock.sh first." >&2
  exit 1
fi

# Build the "sandbox" user with the same UID as the host user (Dockerfile
# handles UID 1000 already being taken by ubuntu:24.04's pre-created user),
# so files written under the /workspace mount keep sane ownership on the host.
# Tag the image per-UID so switching hosts/users doesn't reuse a mismatched image.
HOST_UID="$(id -u)"
IMAGE_NAME="dotfiles-sandbox-${HOST_UID}"

docker build -q -t "$IMAGE_NAME" \
  --build-arg "UID=${HOST_UID}" \
  -f "$DOTFILES_DIR/tools/sandbox/Dockerfile" "$DOTFILES_DIR" >/dev/null

# Preserve the host's default login shell where possible.
case "$(basename "${SHELL:-bash}")" in
  zsh) shell_type=zsh ;;
  *)   shell_type=bash ;;
esac

common_args=(
  --image "$IMAGE_NAME"
  --project "$(pwd)"
  --shell-type "$shell_type"
  --mount "$DOTFILES_DIR/shell/zsh/zshrc:/home/sandbox/dotfiles/shell/zsh/zshrc:ro"
  --mount "$DOTFILES_DIR/starship.toml:/home/sandbox/dotfiles/starship.toml:ro"
)

if [ "$#" -eq 0 ]; then
  # No command: drop into an interactive debug shell that bypasses
  # entrypoint.sh, so no real OPENAI/ANTHROPIC credentials are required (the
  # Auth Proxy container must still be running; see the README).
  exec codex-dock run "${common_args[@]}" --shell
elif [[ "${1:-}" == -* ]]; then
  # Looks like flags: forward verbatim to `codex-dock run` (e.g. `sand --agent
  # claude --task "…" --approval-mode full-auto`, `sand --exec "…"`). This runs
  # through entrypoint.sh, so the Auth Proxy must be running first (see
  # tools/sandbox/install_codex_dock.sh / README).
  exec codex-dock run "${common_args[@]}" "$@"
else
  # Bare command: run it once, non-interactively, through entrypoint.sh and exit.
  exec codex-dock run "${common_args[@]}" --exec "$*"
fi
