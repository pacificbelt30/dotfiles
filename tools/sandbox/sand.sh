#!/usr/bin/env bash
# sand: thin wrapper around `codex-dock run` (pacificbelt30/sandbox-codex, see
# tools/sandbox/install_codex_dock.sh) that builds this repo's sandbox image
# (./Dockerfile) if needed and runs it as a disposable container, with the
# current directory mounted at /workspace.
#
# codex-dock itself auto-detects bash/zsh from the host's $SHELL for
# --shell-type (inherited from this script's environment), except in --shell
# debug mode, which always defaults to bash; --shell-type is passed explicitly
# below only for that case. The dotfiles zsh/starship config is bind-mounted
# read-only at runtime (via --mount) instead of being baked into the image, so
# config edits apply without a rebuild.
#
# Usage:
#   sand                          # build the image (first run only) and enter an interactive shell
#   sand <command...>             # run a command non-interactively and exit (codex-dock run -- <command...>)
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

# Regenerate entrypoint.sh from the currently-installed codex-dock binary
# instead of keeping a hand-copied file in the repo, so it never drifts from
# the Auth Proxy protocol codex-dock actually implements (tools/sandbox/
# Dockerfile COPYs this into the image; entrypoint.sh is what makes
# non-interactive commands and --agent/--task work at all, since --shell is
# the only mode that bypasses it).
codex-dock build --print-entrypoint > "$DOTFILES_DIR/tools/sandbox/entrypoint.sh"
chmod +x "$DOTFILES_DIR/tools/sandbox/entrypoint.sh"

# Build the "sandbox" user with the same UID as the host user (Dockerfile
# handles UID 1000 already being taken by ubuntu:24.04's pre-created user),
# so files written under the /workspace mount keep sane ownership on the host.
# Tag the image per-UID so switching hosts/users doesn't reuse a mismatched image.
HOST_UID="$(id -u)"
IMAGE_NAME="dotfiles-sandbox-${HOST_UID}"

docker build -t "$IMAGE_NAME" \
  --build-arg "UID=${HOST_UID}" \
  -f "$DOTFILES_DIR/tools/sandbox/Dockerfile" "$DOTFILES_DIR"

common_args=(
  --image "$IMAGE_NAME"
  --project "$(pwd)"
  # This custom image already defines the sandbox user with the host UID.
  # Keep the image-default user so HOME remains /home/sandbox and zsh reads
  # the bind-mounted /home/sandbox/.zshrc. codex-dock's "current" mode sets
  # HOME=/var/tmp/codex-home, which bypasses that configuration.
  --user ""
  --mount "$DOTFILES_DIR/shell/zsh/zshrc:/home/sandbox/dotfiles/shell/zsh/zshrc:ro"
  --mount "$DOTFILES_DIR/starship.toml:/home/sandbox/dotfiles/starship.toml:ro"
)

if [ "$#" -eq 0 ]; then
  # No command: start an auth-configured interactive shell through entrypoint.sh.
  # Preserve the host's login shell explicitly so the custom image opens zsh
  # for zsh users while still obtaining credentials from the Auth Proxy.
  case "$(basename "${SHELL:-bash}")" in
    zsh) shell_type=zsh ;;
    *)   shell_type=bash ;;
  esac
  exec codex-dock run "${common_args[@]}" --shell-type "$shell_type"
elif [[ "${1:-}" == -* ]]; then
  # Looks like flags: forward verbatim to `codex-dock run` (e.g. `sand --agent
  # claude --task "…" --approval-mode full-auto`, `sand --exec "…"`). This runs
  # through entrypoint.sh, so the Auth Proxy must be running first (see
  # tools/sandbox/install_codex_dock.sh / README).
  exec codex-dock run "${common_args[@]}" "$@"
else
  # Bare command: run it once, non-interactively, through entrypoint.sh and
  # exit, via codex-dock's native "-- command..." support (exact argv, no
  # manual quoting/joining into a single --exec string).
  exec codex-dock run "${common_args[@]}" -- "$@"
fi
