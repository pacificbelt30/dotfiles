#!/bin/zsh
# dotfilesのセットアップスクリプト
# vim, i3, zsh, picom, rofi, terminator, latex, starship などの設定を配置し、
# 続けて Python(uv) / Node.js(nvm) / AI CLI / Docker / codex-dock のインストールを行う。

set -e
cd "$(dirname "$0")"

# ---- デスクトップ環境(i3/picom/rofi/terminator)の設定を適用するか選択 -------------
# 非対話実行時やCI等では DOTFILES_DESKTOP=yes/no で明示できる。
APPLY_DESKTOP="${DOTFILES_DESKTOP:-}"
if [ -z "$APPLY_DESKTOP" ]; then
  if [ -t 0 ]; then
    read "REPLY?デスクトップ環境(i3/picom/rofi/terminator)の設定を適用しますか? [y/N] "
    case "$REPLY" in
      [yY]*) APPLY_DESKTOP=yes ;;
      *) APPLY_DESKTOP=no ;;
    esac
  else
    APPLY_DESKTOP=no
  fi
fi

# ---- プラグインマネージャ (lazy.nvim) ------------------------------------------
# lazy.nvim は nvim 初回起動時に nvim/lua/plugins/init.lua が自動で clone する
# ため、ここでの事前インストールは不要。
echo "プラグインマネージャは lazy.nvim (nvim 初回起動時に自動導入)"
echo "Plugin manager is lazy.nvim (auto-installed on first nvim launch)"

# ---- ディレクトリ作成 -------------------------------------------------------
echo "設定ファイルを配置するディレクトリを作成"
echo "Create a directory to place the configuration files."
makedir () {
  if [ ! -e "$HOME/$1" ]; then
    mkdir -p "$HOME/$1"
  fi
}
link_path () {
  local src="$1"
  local dst="$2"
  local backup=""
  local suffix=0

  # ln -snf treats an existing real directory as a target directory instead of
  # replacing it. Preserve such directories, then create the link explicitly.
  if [ -L "$dst" ]; then
    rm -f "$dst"
  elif [ -d "$dst" ]; then
    backup="${dst}.dotfiles-backup"
    while [ -e "$backup" ] || [ -L "$backup" ]; do
      suffix=$((suffix + 1))
      backup="${dst}.dotfiles-backup.${suffix}"
    done
    mv "$dst" "$backup"
    echo "warning: existing directory moved to: $backup" >&2
  elif [ -e "$dst" ]; then
    rm -f "$dst"
  fi

  if ! ln -s "$src" "$dst"; then
    if [ -n "$backup" ]; then
      mv "$backup" "$dst"
    fi
    return 1
  fi
}
link_if_exists () {
  local src="$1"
  local dst="$2"
  if [ -e "$src" ]; then
    link_path "$src" "$dst"
  else
    if [ -L "$dst" ]; then
      rm -f "$dst"
    fi
    echo "warning: optional file not found, skip link: $src -> $dst" >&2
  fi
}
makedir .vim
makedir .config
makedir .config/nvim
makedir .config/nvim/colors
if [ "$APPLY_DESKTOP" = yes ]; then
  makedir .config/picom
  makedir .config/terminator
  makedir .config/i3
  makedir .config/rofi
  makedir .config/dunst
  makedir .config/xfce4
  makedir .config/xfce4/terminal
fi

# ---- $HOME 直下の設定ファイル -------------------------------------------------
echo "設定ファイルのリンク貼り付け開始(\$HOME以下)"
echo "Start pasting the link to the configuration file (under \$HOME)."
link_path "$(pwd)"/vimrc "$HOME"/.vimrc
link_path "$(pwd)"/co.vim "$HOME"/.vim/co.vim
link_path "$(pwd)"/tmux/tmux.conf "$HOME"/.tmux.conf
link_path "$(pwd)"/latex/latexmkrc "$HOME"/.latexmkrc
link_path "$(pwd)"/shell/zsh/zshrc "$HOME"/.zshrc
echo "リンク貼り付け終了(\$HOME以下)"
echo "End pasting the link to the configuration file (under \$HOME)."

# ---- $HOME/.config 以下の設定ファイル ------------------------------------------
echo "リンク貼り付け開始(\$HOME/.config/以下)"
echo "Start pasting the link to the configuration file (under \$HOME/.config/)."
# 旧 vimscript 構成の残骸を掃除 (init.vim が残っていると init.lua と競合する)
rm -f "$HOME"/.config/nvim/init.vim "$HOME"/.config/nvim/plugins "$HOME"/.config/nvim/rc
link_path "$(pwd)"/nvim/init.lua "$HOME"/.config/nvim/init.lua
link_path "$(pwd)"/nvim/lua "$HOME"/.config/nvim/lua
link_path "$(pwd)"/nvim/snippets "$HOME"/.config/nvim/snippets
link_path "$(pwd)"/nvim/ftplugin "$HOME"/.config/nvim/ftplugin
link_path "$(pwd)"/starship.toml "$HOME"/.config/starship.toml

if [ "$APPLY_DESKTOP" = yes ]; then
  echo "デスクトップ環境(i3/picom/rofi/terminator)の設定も配置"
  link_path "$(pwd)"/desktop/rofi/config.rasi "$HOME"/.config/rofi/config.rasi
  link_path "$(pwd)"/desktop/rofi/rofi_system.sh "$HOME"/.config/rofi/rofi_system.sh
  link_path "$(pwd)"/desktop/i3/config "$HOME"/.config/i3/config
  link_path "$(pwd)"/desktop/i3/i3blocks_up.conf "$HOME"/.config/i3/i3blocks_up.conf
  link_path "$(pwd)"/desktop/i3/i3blocks_bottom.conf "$HOME"/.config/i3/i3blocks_bottom.conf
  makedir Pictures
  link_if_exists "$(pwd)"/desktop/i3/wallpaper.jpg "$HOME"/Pictures/wallpaper.jpg
  link_path "$(pwd)"/desktop/i3/scripts "$HOME"/.config/i3/scripts
  link_path "$(pwd)"/desktop/terminator/config "$HOME"/.config/terminator/config
  link_path "$(pwd)"/desktop/picom/picom.conf "$HOME"/.config/picom/picom.conf

  # i3wm-setup submodule から持ってくるもの
  link_if_exists "$(pwd)"/i3wm-setup/.config/i3/keybindings "$HOME"/.config/i3/keybindings
  link_if_exists "$(pwd)"/i3wm-setup/.config/xfce4/terminal/terminalrc "$HOME"/.config/xfce4/terminal/terminalrc
  link_if_exists "$(pwd)"/i3wm-setup/.config/xfce4/terminal/accels.scm "$HOME"/.config/xfce4/terminal/accels.scm
  link_if_exists "$(pwd)"/i3wm-setup/.config/dunst/dunstrc "$HOME"/.config/dunst/dunstrc
else
  echo "デスクトップ環境の設定はスキップ(再度実行する場合は DOTFILES_DESKTOP=yes を指定)"
fi
echo "リンク貼り付け終了(\$HOME/.config/以下)"
echo "End pasting the link to the configuration file (under \$HOME/.config/)."

# ---- 言語ランタイムのインストール (Python: uv / Node.js: nvm) -----------------------
echo "Python(uv)のインストール"
./lang/python/install_uv.sh
echo "Node.js(nvm)のインストール"
./lang/node/install_nvm.sh

# ---- AI CLI (Claude Code, Codex) のインストール -----------------------------
echo "Claude Code / Codex CLIのインストール"
./tools/ai/install_ai_clis.sh

# ---- Docker + codex-dock (AI サンドボックス) の導入 ----------------------------
# WSL/VM の Ubuntu 24.04 向け。DOTFILES_DOCKER=yes で明示できる。
APPLY_DOCKER="${DOTFILES_DOCKER:-}"
if [ -z "$APPLY_DOCKER" ]; then
  if [ -t 0 ]; then
    read "REPLY?Docker と codex-dock (AI sandbox) をインストールしますか? [y/N] "
    case "$REPLY" in
      [yY]*) APPLY_DOCKER=yes ;;
      *) APPLY_DOCKER=no ;;
    esac
  else
    APPLY_DOCKER=no
  fi
fi

if [ "$APPLY_DOCKER" = yes ]; then
  echo "Dockerのインストール"
  ./tools/sandbox/install_docker.sh
  echo "codex-dock (sandbox-codex) のインストール"
  ./tools/sandbox/install_codex_dock.sh
else
  echo "Docker / codex-dock のインストールはスキップ (DOTFILES_DOCKER=yes で再実行可能)"
fi

echo "セットアップ完了。シェルを再起動するか 'exec zsh' を実行してください。"
echo "Setup complete. Restart your shell or run 'exec zsh'."
