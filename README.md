# dotfiles

Linux環境の設定ファイル置き場。`install.sh` を実行するとすべての設定が展開される。

## 構成

```
.
├── install.sh             # セットアップの起点。シンボリックリンク配置と言語ランタイム導入を行う
├── shell/zsh/zshrc         # zshの設定 (~/.zshrc にリンク)。プロンプトはstarshipに一本化
├── starship.toml           # starshipの設定 (~/.config/starship.toml にリンク)
├── lang/
│   ├── python/
│   │   ├── install_uv.sh       # Python = uv で管理
│   │   └── pwn/                # pwn(CTF)用のuv仮想環境
│   │       ├── pyproject.toml  # pwntools, ptrlib などの依存定義
│   │       ├── uv.lock
│   │       └── setup_pwn_env.sh
│   └── node/install_nvm.sh     # Node.js = nvm で管理
├── tools/
│   ├── cli/install_cli_tools.sh    # ripgrep, eza, fd, bat, hexyl, binwalk, binutils, gdb, checksec
│   ├── rev/
│   │   ├── install_ghidra.sh       # Ghidra (逆コンパイラ)
│   │   ├── install_ghidrathon.sh   # Ghidrathon (GhidraにPython3スクリプティングを追加)
│   │   ├── install_findcrypt.sh    # GhidraFindcrypt (暗号定数の自動検出)
│   │   ├── install_pwndra.sh       # pwndra (pwn/CTF向けGhidraスクリプト集)
│   │   ├── install_ghidra_mcp.sh   # ghidra-mcp (Ghidra操作をLLMに公開するMCPサーバ)
│   │   └── install_pwndbg.sh       # pwndbg (gdbプラグイン)
│   └── sandbox/
│       ├── Dockerfile              # `sand` で使うサンドボックスイメージ
│       ├── entrypoint.sh           # sand.shが`codex-dock build --print-entrypoint`で都度再生成 (.gitignore)
│       ├── sand.sh                 # build + `codex-dock run` をまとめたラッパー
│       ├── install_docker.sh       # Docker Engine 導入 (Ubuntu 24.04)
│       └── install_codex_dock.sh   # codex-dock ビルド・導入 (Go自動導入付き)
├── tmux/tmux.conf
├── latex/latexmkrc
├── desktop/                 # X11デスクトップ周りの設定
│   ├── i3/
│   ├── picom/
│   ├── rofi/
│   └── terminator/
├── i3wm-setup/              # submodule (endeavouros-i3wm-setup)
├── vimrc, co.vim            # vim設定 (整理は後回し)
└── nvim/                    # neovim設定 (init.lua + lua/ 以下にLuaで記述)
```

## installation

以下のコマンドでgitからdotfilesを持ってくる。
```bash
git clone --recursive https://github.com/pacificbelt30/dotfiles
```
or
```bash
git clone https://github.com/pacificbelt30/dotfiles
git submodule update -i
```

dotfilesディレクトリ直下で以下を実行するとセットアップが開始される。
```bash
zsh install.sh
```

`install.sh` は以下を行う。
1. プラグインマネージャの準備（lazy.nvim は nvim 初回起動時に自動導入されるため事前準備は不要）
2. 各設定ファイルを `$HOME` 以下にシンボリックリンクとして配置
3. `lang/python/install_uv.sh` で uv（Pythonのインストール・バージョン管理）を導入
4. `lang/node/install_nvm.sh` で nvm（Node.jsのインストール・バージョン管理）を導入
5. Claude Code / Codex CLI を導入
6. 希望した場合は Docker Engine と codex-dock を導入

言語ランタイムだけ個別に導入・更新したい場合はそれぞれのスクリプトを直接実行する。
```bash
./lang/python/install_uv.sh
./lang/node/install_nvm.sh
```

## pwn (CTF) 用Python環境

`lang/python/pwn/` に pwntools / ptrlib などpwn用ライブラリを定義した uv プロジェクトを用意している。
ほかのプロジェクトと依存関係を混ぜないよう専用の仮想環境として配置する。

```bash
./lang/python/pwn/setup_pwn_env.sh
source lang/python/pwn/.venv/bin/activate
```

ライブラリを追加・更新したい場合は `lang/python/pwn/pyproject.toml` を編集して
`uv lock && uv sync`（`lang/python/pwn/` 内で実行）する。

含まれるライブラリ: pwntools, ptrlib, ropper, capstone, unicorn, z3-solver, pycryptodome, requests

## rev (リバースエンジニアリング) 用ツール

```bash
./tools/cli/install_cli_tools.sh   # ripgrep, eza, fd, bat, hexyl, binwalk, binutils, gdb, checksec
./tools/rev/install_ghidra.sh      # Ghidra本体 (~/.local/share/ghidra, JDK 21+が必要)
./tools/rev/install_ghidrathon.sh  # Ghidrathon (Python3スクリプティング, install_ghidra.sh必須)
./tools/rev/install_findcrypt.sh   # GhidraFindcrypt (暗号定数の自動検出, install_ghidra.sh必須)
./tools/rev/install_pwndra.sh      # pwndra (pwn/CTF向けGhidraスクリプト集)
./tools/rev/install_ghidra_mcp.sh  # ghidra-mcp (MCPサーバ, install_ghidra.sh必須, Maven必須)
./tools/rev/install_pwndbg.sh      # pwndbg (gdb起動時に自動ロードされる)
```

- `install_cli_tools.sh` はpacman/aptを検出してパッケージを導入し、Debian/Ubuntuで
  `fd`/`bat` が `fdfind`/`batcat` という名前になる問題は `~/.local/bin` にシンボリックリンクして解消する。
  `checksec` はディストリ間で差異が出ないよう単体スクリプトとして導入する。
- `install_ghidra.sh` はGitHubの最新リリースを取得して展開し、`ghidra` コマンドとして使えるようにする。
  あわせて公開されているFunctionIDデータベース（[Trellix ARC FIDBs](https://github.com/advanced-threat-research/FIDBs)：
  openssl/zlib/boostなど、[threatrack/ghidra-fidb-repo](https://github.com/threatrack/ghidra-fidb-repo)：
  glibc/Qt5/SDLなど）を `~/.local/share/ghidra-fidb/<trellix|threatrack>` にgit cloneし、
  `.fidb` ファイルをGhidra本体の`Ghidra/Features/FunctionID/data/`へシンボリックリンクする。ファイル名が
  重複しないため両方をそのまま共存させている。Ghidra起動後は「Choose Active FidDb」/「Attach existing FidDb」
  ダイアログの初期ディレクトリに標準のFIDBと並んで表示され、追加設定なしでFunctionID解析に使える。
  最新版への更新は `git -C ~/.local/share/ghidra-fidb/<trellix|threatrack> pull` を直接実行するか、
  `install_ghidra.sh` を再実行すればよい（Ghidra自体が既に導入済みでもFIDBのpullだけ行われる）。
  初期設定として起動時のTipsを非表示にし、Flat Darkテーマを適用する。
- `install_ghidrathon.sh` は[Ghidrathon](https://github.com/mandiant/Ghidrathon)（FLARE teamによるGhidraへの
  Python3スクリプティング追加拡張、Jythonの代替）を導入する。依存の`jep`はJDKに対してネイティブビルドされるため、
  `lang/python/pwn`のCTF用venvとは分離した専用venv（`~/.local/share/ghidrathon/venv`、uv管理）を作り、そこに
  Ghidrathonを紐付ける。これによりGhidraスクリプトから`lang/python/pwn`とは独立にPython3の任意パッケージを
  使えるようになる。導入後はGhidra側で「File > Install Extensions...」からGhidrathonが有効になっているか確認し、
  再起動するとScript Managerに「Python 3」スクリプトタイプが現れる。
- `install_findcrypt.sh` は[GhidraFindcrypt](https://github.com/antoniovazquezblanco/GhidraFindcrypt)
  （IDA Pro定番のFindCryptのGhidra移植、AES/DES/RC4/SHA/CRCなどの暗号定数を自動検出）を導入する。
  リリースはGhidraのバージョンごとにビルドされているため、`Ghidra/application.properties`から導入済みの
  Ghidraバージョンを読み取り、一致するビルドをGitHubから取得して`Ghidra/Extensions/`に展開する。導入後は
  Ghidrathonと同様「File > Install Extensions...」で有効化を確認して再起動すると、Auto Analysisに
  「Find Crypt」が追加され、解析時に自動で暗号定数へラベル・コメントが付く。
- `install_pwndra.sh` は[pwndra](https://github.com/0xb0bb/pwndra)（pwn/CTF向けGhidraスクリプト集。既知定数の
  可読化、syscall注釈、文字表示変換、ロード時にmain()へ自動ジャンプ、など。x86/amd64/arm/aarch64/mips/powerpc/
  sparc/sh/hppa/m68kの13アーキテクチャに対応）を`~/.local/share/pwndra`にgit cloneする。拡張機能ではなく素の
  Jythonスクリプト（Ghidra標準の「Python」スクリプトタイプ）なので、Ghidra側の追加設定は「Window > Script
  Manager」でScript Directoriesに`~/.local/share/pwndra/scripts`を追加するだけでよい。FIDBと同様、後から
  `git -C ~/.local/share/pwndra pull`（またはこのスクリプトの再実行）で最新化できる。
- `install_ghidra_mcp.sh` は[bethington/ghidra-mcp](https://github.com/bethington/ghidra-mcp)を導入する。
  乱立するGhidra向けMCPサーバの中で機能面（struct/enum作成、バイトパッチ、opt-inスクリプト実行、P-codeエミュ
  レーション、ライブデバッガ連携、Ghidra Server/複数人共同編集、バイナリ間ドキュメント転写など）が最も広かった
  ため選定した。Java製Ghidraプラグイン（Maven、リポジトリ同梱の`tools.setup`でbuild/deploy）とPython製MCP
  ブリッジ（uv管理）の2段構成で、`~/.local/share/ghidra-mcp`にgit cloneして両方を用意する。Maven未導入の場合は
  他の依存（java/uv）と同様にエラーで案内するだけで自動インストールはしない。導入後に必要な手動手順：
  1. Ghidra側で「File > Configure > Configure All Plugins」からGhidraMCPを有効化して再起動、
  2. CodeBrowserで対象バイナリを開いた状態で「Tools > GhidraMCP > Start MCP Server」（既定で`localhost:8089`）、
  3. Claude Codeなど任意のMCPクライアントへブリッジを登録
     （例: `claude mcp add ghidra -- uv run --directory ~/.local/share/ghidra-mcp bridge-mcp-ghidra`）。
- `install_pwndbg.sh` は `~/.gdbinit` にpwndbgを登録し、gdb起動時に自動で読み込まれるようにする。

これらは `install.sh` からは呼ばれない（重い・sudoが必要なため）。必要なときに個別に実行する。

## sandbox（`sand` コマンド）

カレントディレクトリを `/workspace` としてマウントしたDockerコンテナに入るための `sand` コマンドを用意している
（`shell/zsh/zshrc` で定義、実体は `tools/sandbox/sand.sh`）。中身は後述の
[codex-dock](https://github.com/pacificbelt30/sandbox-codex) の `codex-dock run`
の薄いラッパーで、`tools/sandbox/Dockerfile` をbuildしたイメージを渡している。事前に
`tools/sandbox/install_codex_dock.sh` で codex-dock を導入し、Auth Proxy
（`codex-dock proxy build && codex-dock proxy run`）を起動しておく必要がある。

```bash
cd ~/ctf/some_challenge
sand                                     # イメージをbuildし（初回のみ時間がかかる）、コンテナ内で対話シェルに入る
sand file ./chall                        # 引数はコマンドとして非対話実行して終了 (codex-dock run -- <command...>)
sand --agent claude --task "このバイナリの脆弱性を調べて" --approval-mode full-auto
                                          # "-" で始まる引数は codex-dock run にそのまま渡す
                                          # (--agent/--task/--approval-mode/--detach など)
```

引数なし（対話シェル）はホストの `$SHELL`（bash/zsh、それ以外はbashにフォールバック）をそのまま引き継ぐ、
`--shell`（entrypoint.shをバイパスする生シェル。実際のOPENAI/ANTHROPIC認証情報は不要。`--shell`はこの
自動判定の対象外なので明示的に`--shell-type`を渡している）。引数がハイフンで始まらない場合はコンテナ内で
1回だけ実行するコマンドとして`codex-dock run -- <command...>`に渡され、ハイフンで始まる場合は
`codex-dock run` のフラグとしてそのまま転送される（`--agent`/`--task`など）。後者2つはentrypoint.sh
経由で動くため Auth Proxy コンテナが起動している必要があり（上記）、`--shell-type`未指定時はcodex-dock
側がホストの`$SHELL`から自動判定する。

`tools/sandbox/entrypoint.sh` はリポジトリにvendorされたファイルではなく、`sand.sh`がbuildのたびに
`codex-dock build --print-entrypoint` で（インストール済みのcodex-dockから）再生成する
（`.gitignore`済み）。手動コピーだとAuth Proxyのプロトコル変更に追従し損ねるリスクがあるため。

`shell/zsh/zshrc` / `starship.toml` はイメージにバンドルせず、`--mount ...:ro` でホストの
ファイルをread-onlyでマウントするため、設定を変更してもイメージの再buildは不要。

コンテナには pwn(CTF)用venv、pwndbg、Codex CLI / Claude Code、
ripgrep/eza/fd/bat/hexyl/binwalk/binutils/gdb/checksec を含む。GUIが必要なGhidraはコンテナには含めていない
（ホスト側で `tools/rev/install_ghidra.sh` を使う）。
リポジトリを `~/dotfiles` 以外に置いている場合は `DOTFILES_DIR` を上書きする。

codex-dock は用途別の Docker イメージを使い分ける「テンプレート」機能も持っている
（`codex-dock build --template pwn` など、`~/.config/codex-dock/templates/` に自作テンプレートも置ける）。
`sand` は常に `tools/sandbox/Dockerfile` 側のイメージを使うため、他のテンプレートを試したい場合は
`codex-dock run --template <name>` を直接使う（詳細は
[codex-dockのrunコマンド](https://github.com/pacificbelt30/sandbox-codex/blob/main/doc/commands/run.md)を参照）。

## Docker + codex-dock（AI サンドボックス）

Ubuntu 24.04（WSL2 / VM）向けに Docker Engine と
[codex-dock](https://github.com/pacificbelt30/sandbox-codex)
（AI コーディングエージェントを隔離コンテナで実行するマネージャ）を導入できる。

```bash
# Docker Engine のインストール
./tools/sandbox/install_docker.sh

# codex-dock のビルド・インストール（Go も自動導入）
./tools/sandbox/install_codex_dock.sh
```

`install.sh` の実行時にも `DOTFILES_DOCKER=yes` で一括導入できる。

```bash
DOTFILES_DOCKER=yes zsh install.sh
```

インストール後の初期セットアップ:

```bash
codex-dock network create
codex-dock proxy build && codex-dock proxy run
export OPENAI_API_KEY=sk-... && export ANTHROPIC_API_KEY=sk-ant-...
codex-dock auth set
codex-dock build
codex-dock run --agent claude --approval-mode full-auto
```

## shell

シェルは zsh。フレームワーク (prezto等) は使わず、`shell/zsh/zshrc` 単体で完結させている。
プロンプトは [starship](https://starship.rs/) のみを使用し、powerlevel10kなど他のプロンプト実装は導入しない。
マシン固有の設定は `~/.zshrc.local`（gitには置かない）に書くと `zshrc` の最後で自動的に読み込まれる。

## neovim

設定は Lua で記述している（`nvim/init.lua` + `nvim/lua/` 以下）。プラグイン管理は lazy.nvim。
現在のプラグイン構成は Neovim 0.11 以上を前提にしている。Ubuntu 24.04 の apt 版
Neovim 0.9.5 では `blink.cmp` / `nvim-lspconfig` / `telescope.nvim` などが起動時に
バージョンエラーになるため、公式 tarball / AppImage / PPA などで新しい Neovim を入れる。

設定ファイルの静的チェック（構文チェック + luacheck）:

```bash
./nvim/tests/check.sh
```

nvim 本体やプラグインのインストールは不要。`luac`（lua5.x）と `luacheck` があれば実行でき、
無いものは自動でスキップする。push / PR 時には `.github/workflows/nvim-lua-lint.yml` が
同じチェックを CI で実行する。

## requirements or recommended

- zsh シェル
- [starship](https://starship.rs/) rust製プロンプト
- [uv](https://docs.astral.sh/uv/) Pythonのインストール・パッケージ管理 (`lang/python/install_uv.sh`)
- [nvm](https://github.com/nvm-sh/nvm) Node.jsのバージョン管理 (`lang/node/install_nvm.sh`)
- fzf あいまい検索
- [eza](https://github.com/eza-community/eza) `ls` の代替 (`tools/cli/install_cli_tools.sh`、旧exaから移行)
- ripgrep, fd, bat, hexyl, binwalk, binutils, gdb, checksec (`tools/cli/install_cli_tools.sh`)
- [Ghidra](https://ghidra-sre.org/) / [pwndbg](https://github.com/pwndbg/pwndbg) (`tools/rev/`)
- Docker (`sand` コマンドおよび codex-dock で必要。`tools/sandbox/install_docker.sh`)
- [codex-dock](https://github.com/pacificbelt30/sandbox-codex) AIエージェントの隔離実行 (`tools/sandbox/install_codex_dock.sh`)
- vim / neovim 0.11+ エディタ
- i3-wm (i3-gaps) ウィンドウマネージャ
- i3-blocks ステータスバー
- rofi アプリケーションランチャ
- tmux 仮想端末
- xfce4-terminal or terminator ターミナルエミュレータ
- picom (compton) 透過ソフトウェア
