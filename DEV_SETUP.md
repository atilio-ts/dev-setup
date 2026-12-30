# Developer Setup — Atilio Villalba

> Last updated: 2026-12-17
> Goal: replicate this exact environment on a new macOS (Apple Silicon) machine from scratch.

---

## Table of Contents

1. [System Overview](#1-system-overview)
2. [Homebrew](#2-homebrew)
3. [Shell — Zsh + Oh My Zsh + Powerlevel10k](#3-shell--zsh--oh-my-zsh--powerlevel10k)
4. [Terminal Tools & Aliases](#4-terminal-tools--aliases)
5. [Git](#5-git)
6. [Node.js — mise + pnpm + bun](#6-nodejs--mise--pnpm--bun)
7. [Java — mise](#7-java--mise)
8. [Neovim (LazyVim)](#8-neovim-lazyvim)
9. [Terminal Editors — nano & vim](#9-terminal-editors--nano--vim)
10. [Docker](#10-docker)
11. [JetBrains IDEs](#11-jetbrains-ides)
12. [VS Code](#12-vs-code)
13. [Terminal Emulators — iTerm2 & Terminal.app](#13-terminal-emulators--iterm2--terminalapp)
14. [macOS Apps & System Config](#14-macos-apps--system-config)
15. [Claude Code](#15-claude-code)
16. [Spicetify](#16-spicetify)
17. [Claude Code Stats](#17-claude-code-stats)
    - [Pixel Agents](#pixel-agents)
18. [opencode](#18-opencode)
19. [omp](#19-omp)

---

## 1. System Overview

- **OS:** macOS (Apple Silicon — arm64)
- **Shell:** `/bin/zsh`
- **Default editor:** `nvim`
- **Package manager:** Homebrew (`/opt/homebrew`)

---

## 2. Homebrew

### Install

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"
```

### Brewfile — one-command restore

A `~/Brewfile` is kept at the home directory. On a new machine, after installing Homebrew, run:

```bash
brew bundle install --file=~/Brewfile
```

This installs all formulas and casks at once. To update the Brewfile after installing new packages:

```bash
brew bundle dump --file=~/Brewfile --force
```

> **Note:** `brew bundle dump` only captures explicitly installed packages, not those installed as dependencies. The manual formula list below is the authoritative reference — use it to cross-check after a bundle restore. The Brewfile also taps `anomalyco/tap`, `can1357/tap`, `chattymin/tap`, `lucassabreu/tap` and `okooo5km/tap` — `brew bundle` adds them itself.

### Formulas

```bash
brew install \
  act \
  apktool \
  asimov \
  atuin \
  awscli \
  bash \
  bat \
  btop \
  cowsay \
  direnv \
  dive \
  eza \
  fd \
  fnm \
  fortune \
  ffmpeg \
  fx \
  fzf \
  gh \
  git \
  git-delta \
  git-filter-repo \
  git-lfs \
  git-open \
  gnupg \
  gradle \
  gradle-completion \
  groovy \
  gum \
  hyperfine \
  jadx \
  jenv \
  jq \
  kubernetes-cli \
  lazydocker \
  lazygit \
  libpq \
  maven \
  minikube \
  mole \
  nano \
  navi \
  neovim \
  ninja \
  openjdk \
  openjdk@21 \
  openjdk@25 \
  overmind \
  pipx \
  poppler \
  powerlevel10k \
  pygments \
  python@3.14 \
  repomix \
  ripgrep \
  rtk \
  scrcpy \
  spicetify-cli \
  telnet \
  tmux \
  tokei \
  trash \
  vcprompt \
  viddy \
  xh \
  yazi \
  zellij \
  zoxide \
  zsh-autosuggestions \
  can1357/tap/omp
```

> `zsh-syntax-highlighting` is installed as an Oh My Zsh custom plugin — see shell section.

After installing `git-lfs`, initialize it:
```bash
git lfs install
```

### Casks

```bash
brew install --cask \
  appcleaner \
  aws-vault-binary \
  claude-code \
  lucassabreu/tap/clockify-cli \
  codexbar \
  dbeaver-community \
  docker-desktop \
  firefox@developer-edition \
  font-meslo-for-powerlevel10k \
  github \
  handy \
  okooo5km/tap/hipixel \
  instantview \
  intellij-idea \
  iterm2 \
  itermai \
  itsycal \
  keystore-explorer \
  logi-options+ \
  logitech-g-hub \
  mattermost \
  microsoft-teams \
  obsidian \
  openmtp \
  openvpn-connect \
  pinta \
  chattymin/tap/poke-token-bar \
  postman \
  realvnc-connect-viewer \
  rectangle \
  redis-insight \
  rider \
  spotify \
  stats \
  sublime-text \
  visual-studio-code \
  vlc \
  webstorm \
  windows-app \
  zoom
```

> `docker-desktop`, `logitech-g-hub`, `logi-options+`, `openvpn-connect`, `realvnc-connect-viewer`, `windows-app`, `microsoft-teams` run a privileged `.pkg`/installer post-install step that needs `sudo` — run this block from an interactive terminal (not scripted/headless), you'll get password prompts partway through.

---

## 3. Shell — Zsh + Oh My Zsh + Powerlevel10k

### Oh My Zsh

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
```

### Custom plugins (clone into `~/.oh-my-zsh/custom/plugins/`)

```bash
git clone https://github.com/zsh-users/zsh-autosuggestions ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions
git clone https://github.com/zsh-users/zsh-syntax-highlighting ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting
```

> Both plugins are also available as brew formulas (`brew install zsh-autosuggestions`), but the Oh My Zsh plugin versions are used here — loaded via the `plugins=()` array in `.zshrc`. Don't mix both sources.

### `~/.zprofile`

Runs before `.zshrc` on login shells. The line that matters initializes Homebrew so it's available to everything that follows (Docker Desktop and other installers append their own `PATH` lines here automatically):

```zsh
eval "$(/opt/homebrew/bin/brew shellenv)"
```

Copy to new machine:

```bash
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' > ~/.zprofile
```

### `~/.zshrc`

```zsh
MAILCHECK=0

# Powerlevel10k instant prompt — must stay near the top
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# ARM Homebrew (Apple Silicon)
eval "$(/opt/homebrew/bin/brew shellenv)"

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="powerlevel10k/powerlevel10k"
ZSH_COLORIZE_STYLE="colorful"

# Docker CLI completions (must be before oh-my-zsh)
fpath=($HOME/.docker/completions $fpath)

plugins=(
  git
  aws
  battery
  branch
  colored-man-pages
  colorize
  command-not-found
  copyfile
  docker
  docker-compose
  git-commit
  git-extras
  github
  gitignore
  gradle
  iterm2
  jira
  jsontools
  macos
  mvn
  node
  npm
  python
  sudo
  tldr
  vscode
  zsh-autosuggestions
  zsh-syntax-highlighting
)

source $ZSH/oh-my-zsh.sh

# Powerlevel10k config
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# mise (version manager — Node, Java, etc.)
eval "$($HOME/.local/bin/mise activate zsh)"

# fzf shell integration
source <(fzf --zsh)

# zoxide (smart cd)
eval "$(zoxide init zsh)"

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# Default editor
export EDITOR=nvim
export VISUAL=nvim

# Python 3.14
export PATH="/opt/homebrew/opt/python@3.14/libexec/bin:$PATH"

# PATH extras
PATH=~/.console-ninja/.bin:$PATH
export PATH="$HOME/.local/bin:$PATH"

# direnv
eval "$(direnv hook zsh)"

# atuin (shell history)
eval "$(atuin init zsh)"

# navi (interactive cheatsheet — Ctrl+G)
eval "$(navi widget zsh)"

# Aliases — better defaults
alias ls='eza --icons --group-directories-first'
alias ll='eza -la --icons --group-directories-first --git'
alias cat='bat --paging=never'
alias watch='viddy'
alias lg='lazygit'
alias lzd='lazydocker'

export PATH=$PATH:$HOME/.spicetify
```

> All shell config paths use `$HOME` and are portable. `~/.claude/settings.json` also uses `$HOME` in hook commands and `~/` in permission rules.

### Powerlevel10k

The theme is configured with the **rainbow** style, **Nerd Fonts** (`MesloLGS NF`), powerline separators, 1-line compact prompt, and the following segment layout:

- **Left:** `os_icon` → `dir` → `vcs`
- **Right:** `status`, `command_execution_time`, `background_jobs`, `direnv`, `kubecontext`, `aws`, `context`, `time`

After installing, run the wizard to regenerate `~/.p10k.zsh`:

```bash
p10k configure
```

Or copy the existing `~/.p10k.zsh` file directly from the old machine — it is self-contained.

**Font:** Install `font-meslo-for-powerlevel10k` (already in brew casks above), then set the terminal font to `MesloLGS NF`.

---

## 4. Terminal Tools & Aliases

| Alias | Replaces | Package |
|-------|----------|---------|
| `ls` | `ls` | `eza --icons --group-directories-first` |
| `ll` | `ls -la` | `eza -la --icons --group-directories-first --git` |
| `cat` | `cat` | `bat --paging=never` |
| `watch` | `watch` | `viddy` |

### Other notable tools

| Tool | Purpose |
|------|---------|
| `atuin` | Shell history with sync (v18.23.0) — run `atuin login` to sync history across machines. Non-default config in `~/.config/atuin/config.toml`: `enter_accept = true`, `workspaces = true` |
| `bat` | Syntax-highlighted `cat` |
| `btop` | Resource monitor |
| `direnv` | Per-directory environment variables |
| `eza` | Modern `ls` with icons and git status |
| `fd` | Fast `find` alternative |
| `fzf` | Fuzzy finder (shell integration enabled) |
| `fx` | Terminal JSON viewer |
| `gh` | GitHub CLI (v2.102.0) |
| `git-delta` | Side-by-side diff pager |
| `git-open` | Open repo in browser |
| `gum` | Interactive shell scripts |
| `jq` | JSON processor |
| `lazygit` | Terminal git UI (v0.66.0) — alias `lg` |
| `mole` | macOS deep clean and optimization CLI (mole.fit) |
| `overmind` | Process manager (Procfile-based) |
| `tmux` | Terminal multiplexer — config tracked at `tmux/tmux.conf` (prefix `Ctrl+a`, mouse on, vi copy-mode keys, `pbcopy` on yank) |
| `ripgrep` | Fast grep (`rg`) |
| `trash` | Safe `rm` (moves to trash) |
| `viddy` | Modern `watch` |
| `xh` | Friendly HTTP client |
| `yazi` | Terminal file manager |
| `zellij` | Terminal multiplexer |
| `zoxide` | Smart `cd` with frecency |
| `act` | Run GitHub Actions workflows locally |
| `dive` | Inspect Docker image layers |
| `lazydocker` | Docker TUI — alias `lzd` |
| `hyperfine` | Benchmark shell commands |
| `tokei` | Count lines of code by language |
| `navi` | Interactive cheatsheet (`Ctrl+G` in shell) — run `navi repo add denisidoro/cheats` to populate with community cheatsheets |
| `git-filter-repo` | Rewrite git history (email, paths, etc.) — modern `filter-branch` replacement |
| `git-lfs` | Git Large File Storage — must run `git lfs install` after setup |
| `gh copilot` | Built into `gh` — explains shell commands (`gh copilot explain`) |

### Python tools — pipx

`pipx` installs Python CLI tools in isolated environments and exposes them on `$PATH` via `~/.local/bin`. Installed via brew.

```bash
brew install pipx
```

| Tool | Install |
|------|---------|
| `code-review-graph` | `pipx install code-review-graph` |

> `~/.local/bin` must be in `$PATH` (already in `.zshrc`).

---

## 5. Git

### `~/.gitconfig`

```ini
[user]
    name = Atilio Villalba
    email = you@example.com

[core]
    pager = delta

[interactive]
    diffFilter = delta --color-only

[delta]
    navigate = true
    side-by-side = true
    line-numbers = true
    syntax-theme = Monokai Extended
    hyperlinks = true

[merge]
    conflictstyle = diff3

[diff]
    colorMoved = default

[filter "lfs"]
    clean = git-lfs clean -- %f
    smudge = git-lfs smudge -- %f
    process = git-lfs filter-process
    required = true

[init]
    defaultBranch = main

[credential]
    helper = osxkeychain
```

### `~/.gitignore_global`

Register it with git (required — not automatic):

```bash
git config --global core.excludesfile ~/.gitignore_global
```

Contents:

```
# macOS
.DS_Store
._.DS_Store
**/.DS_Store
**/._.DS_Store

# Environment / secrets
.env
.env.local
.env.*.local
*.pem
*.key

# Logs
*.log
logs/

# Editor / IDE
.idea/
*.iml
.vscode/
*.swp
*.swo
*~

# direnv
.direnv/

# OS temp files
Thumbs.db
```

### `~/.config/git/ignore`

A second global gitignore (separate from `~/.gitignore_global`) used for tool-specific patterns that shouldn't live in the main file:

```
**/.claude/settings.local.json
```

No registration needed: `~/.config/git/ignore` is git's XDG default for `core.excludesfile`.

> Because `core.excludesfile` is explicitly set to `~/.gitignore_global`, git reads only that file — the XDG `~/.config/git/ignore` is consulted only when `core.excludesfile` is unset. To make its pattern effective, add `**/.claude/settings.local.json` to `~/.gitignore_global` (or point `core.excludesfile` at the XDG file instead). Do not run `git config --global core.excludesfile ~/.config/git/ignore` on top of the existing setting — it replaces the `~/.gitignore_global` registration.

The config also contains **Conventional Commits git aliases** (`feat`, `fix`, `refactor`, `docs`, `style`, `test`, `perf`, `build`, `ci`, `chore`, `wip`, `rev`) that accept `-s <scope>` and `-a` (attention/breaking) flags. These come from the `git-commit` Oh My Zsh plugin setup — copy the `[alias]` section from the old `~/.gitconfig` directly.

---

## 6. Node.js — mise + pnpm + bun

mise is the standard choice for Node/Java version management on every machine except the primary one, which uses jenv (Java, JDKs under `~/Library/Java/JavaVirtualMachines`, global Corretto 25) and fnm (Node) instead. On that machine `~/.zshrc` activates jenv rather than mise.

### Current versions

| Tool | Version |
|------|---------|
| Node.js | `v24.13.1` (default) |
| npm | `11.13.0` |
| pnpm | `11.2.2` |
| bun | `1.3.14` |

### Setup with mise

```bash
# Install mise
curl https://mise.run | sh
echo 'eval "$($HOME/.local/bin/mise activate zsh)"' >> ~/.zshrc

# Install Node
mise install node@24.13.1
mise use --global node@24.13.1

# Install pnpm globally
npm install -g pnpm

# Install bun
curl -fsSL https://bun.sh/install | bash
```

---

## 7. Java — mise

### Installed JDKs (Amazon Corretto via mise)

| Version | Status |
|---------|--------|
| `corretto-21.0.10` | installed |
| `corretto-24.0.2` | installed ← **global default** |

Also installed via brew: `openjdk@21` (21.0.12).

### Setup with mise

```bash
mise install java@corretto-21
mise install java@corretto-24
mise use --global java@corretto-24
```

### Gradle user properties

Config lives at `~/.gradle/gradle.properties` and applies to every project, whichever JDK manager (mise or jenv) provides Java. `org.gradle.configuration-cache=true` reuses the configuration phase between builds; a project with an incompatible plugin can opt out with `org.gradle.configuration-cache=false` in its own `gradle.properties`. `org.gradle.daemon.idletimeout=900000` stops a daemon after 15 idle minutes instead of 3 hours: every Gradle version keeps its own daemon with a 2 GB heap, which adds up while IntelliJ, Rider and Docker are open.

```bash
mkdir -p ~/.gradle
cp gradle/gradle.properties ~/.gradle/gradle.properties
```

---

## 8. Neovim (LazyVim)

### Install

```bash
brew install neovim
```

### Config: LazyVim (default install, no custom plugins)

```bash
# Clone LazyVim starter
git clone https://github.com/LazyVim/starter ~/.config/nvim
rm -rf ~/.config/nvim/.git
```

The config is a **stock LazyVim install** with no custom plugin overrides (the `lua/plugins/` directory only has the example file). Options and keymaps files are also empty — all defaults.

#### Installed plugins (from `lazy-lock.json`)

- `LazyVim` — distro framework
- `blink.cmp` — completion
- `bufferline.nvim` — buffer tabs
- `catppuccin` — color scheme (alternative)
- `conform.nvim` — auto-formatting
- `flash.nvim` — fast navigation
- `friendly-snippets` — snippet library
- `gitsigns.nvim` — git decorations
- `grug-far.nvim` — find & replace
- `lazy.nvim` — plugin manager
- `lazydev.nvim` — Lua dev tools
- `lualine.nvim` — status line
- `mason.nvim` + `mason-lspconfig.nvim` — LSP installer
- `mini.ai`, `mini.icons`, `mini.pairs` — mini utilities
- `noice.nvim` + `nui.nvim` — UI improvements
- `nvim-lint` — linting
- `nvim-lspconfig` — LSP configs
- `nvim-treesitter` + textobjects + autotag — syntax
- `persistence.nvim` — session management
- `plenary.nvim` — utility library
- `snacks.nvim` — various QoL snacks
- `todo-comments.nvim` — highlight TODOs
- `tokyonight.nvim` — color scheme (default)
- `trouble.nvim` — diagnostics panel
- `ts-comments.nvim` — treesitter comments
- `which-key.nvim` — keybinding hints

---

## 9. Terminal Editors — nano & vim

Both `nano` and `vim` are available for quick terminal edits. `nvim` (LazyVim) is the primary editor for real work; these cover fast one-liners, server edits, or situations where nvim isn't available.

### nano

**Install:** `brew install nano` (already in Brewfile)

Config lives at `~/.nanorc`. A custom TypeScript syntax file lives at `~/.nano/typescript.nanorc`.

#### `~/.nanorc`

```
## Appearance
set linenumbers
set numbercolor yellow,normal
set titlecolor brightwhite,blue
set statuscolor brightwhite,green
set errorcolor brightwhite,red
set selectedcolor brightwhite,magenta
set stripecolor ,yellow

## Editor behaviour
set autoindent
set tabsize 2
set tabstospaces
set softwrap
set atblanks
set mouse
set constantshow
set smarthome
set zap

## Search
set casesensitive

## History & undo
set historylog
set positionlog

## Brackets
set matchbrackets "(<[{)>]}"

## Syntax highlighting — bundled
include "/opt/homebrew/share/nano/*.nanorc"
include "/opt/homebrew/share/nano/extra/*.nanorc"

## Syntax highlighting — user-defined
include "~/.nano/typescript.nanorc"
```

#### `~/.nano/typescript.nanorc`

Custom syntax highlighting for `.ts` and `.tsx` files. Covers: keywords, built-in types, common built-ins, decorators, strings (including template literals), numbers (decimal + hex), line/block comments, and JSX tags.

Restore on a new machine:

```bash
mkdir -p ~/.nano
cp nano/nanorc ~/.nanorc
cp nano/typescript.nanorc ~/.nano/typescript.nanorc
```

---

### vim

**Install:** Ships with macOS at `/usr/bin/vim` — no extra install needed. The system vim is used (no Homebrew override).

Config lives at `~/.vimrc`.

#### `~/.vimrc`

| Section | Settings |
|---------|---------|
| Basics | `nocompatible`, filetype plugin/indent, syntax on, `utf-8` |
| Appearance | Line numbers + relative numbers, cursor line, color column at 120, `habamax` colorscheme, `laststatus=2`, wildmenu, `scrolloff=8` |
| Editing | 4-space tabs (`expandtab`), `autoindent`, `smartindent`, mouse enabled, clipboard = system (`unnamed`) |
| Search | `hlsearch`, `incsearch`, `ignorecase`, `smartcase` |
| Files | `noswapfile`, `nobackup`, `autoread` |
| Key remaps | `jj` → `<Esc>` in insert mode · `<CR>` → `:nohlsearch` · `Ctrl+S` → `:w` |

Restore on a new machine:

```bash
cp vim/vimrc ~/.vimrc
```

---

## 9b. Firefox Developer Edition

Installed with the `firefox@developer-edition` cask. Settings come from [Betterfox](https://github.com/yokoffing/Betterfox) (`user.js`, version 154) plus a few personal overrides.

### user.js

`firefox/user.js` is the Betterfox file with these overrides under `MY OVERRIDES`:

| Pref | Value | Why |
|---|---|---|
| `security.enterprise_roots.enabled` | `true` | trust root certificates installed in macOS (VPN / corporate proxy CA) |
| `browser.startup.page` | `3` | restore tabs on startup |
| `dom.security.https_only_mode_pbm` | `true` | HTTPS-only in private windows too |
| `browser.tabs.unloadOnLowMemory` | `true` | unload tabs before macOS starts swapping |
| `dom.ipc.processCount.webIsolated` | `1` | one content process per site instead of several |
| `dom.ipc.processPrelaunch.enabled` | `false` | no spare content process kept in memory |
| `browser.sessionhistory.max_total_viewers` | `2` | fewer pages cached for Back/Forward |
| `browser.newtab.preload` | `false` | don't preload the new tab page |
| `browser.sessionstore.restore_pinned_tabs_on_demand` | `true` | pinned tabs load when first opened |
| `browser.sessionstore.interval` | `300000` | save the session every 5 minutes |

`setup.sh` copies it into the `*.dev-edition-default` profile. Open Firefox once first so the profile exists, then close it before copying, otherwise Firefox rewrites `prefs.js` on exit.

```bash
cp firefox/user.js ~/Library/Application\ Support/Firefox/Profiles/<id>.dev-edition-default/user.js
```

To update: replace the Betterfox section with the newest upstream `user.js`, keep the overrides block, and verify with `about:config`.

### uBlock Origin

Install it from addons.mozilla.org, then add the yokoffing filter list: uBlock Origin → Dashboard → Filter lists → Import, paste and click Apply changes:

```
https://raw.githubusercontent.com/yokoffing/filterlists/main/privacy_essentials.txt
```

The guidelines are at [yokoffing/filterlists](https://github.com/yokoffing/filterlists#guidelines); keep the number of enabled lists low.

### Manual steps

- Set a Primary Password: Settings → Privacy & Security → Use a Primary Password. Store it outside Firefox; if it is lost, saved logins cannot be recovered.
- Enable "Require device sign in to manage passwords".
- Secure DNS (DoH) is not configured; it can conflict with the OpenVPN DNS.
- The terminal can't read the profile folder (macOS privacy protection), so `setup.sh` may fail to copy `user.js`. Copy it from Finder: `about:support` → Profile Folder → Show in Finder.

### Extensions

Kept to the minimum, since every extension injects scripts into every tab: uBlock Origin, Consent-O-Matic, Multi-Account Containers, Auto Tab Discard (unload tabs after ~15 idle minutes), Clockify, React Developer Tools, LanguageTool, Authenticator, Tab Session Manager, Imagus and Save webP as PNG. Don't add another ad or tracker blocker (Privacy Badger, DuckDuckGo, Malwarebytes, ClearURLs): uBlock Origin and Betterfox already cover them. Firefox already formats JSON, so no JSON formatter either.

---

## 10. Docker

**Docker Desktop** is used (not Docker Engine standalone).

- Version: `4.94.0`
- Architecture: `aarch64`
- Install: `brew install --cask docker-desktop`

No custom daemon config. Docker Compose is bundled with Docker Desktop.

### Resources

Settings → Resources: **4 GB** memory and **8 CPUs** (the machine has 16 GB and 12 cores; local containers use a few hundred MB and the IDEs need the rest). Resource Saver stays on, so the VM pauses when idle. Docker is not a login item; start it when needed. Clean the build cache with `docker builder prune -f` and dangling images with `docker image prune -f`. Never prune volumes: local databases live there.

Docker CLI completions are added in `.zshrc`:
```zsh
fpath=($HOME/.docker/completions $fpath)
```

---

## 11. JetBrains IDEs

Installed directly via brew cask (one cask per IDE, no JetBrains Toolbox):

| IDE | Purpose | Cask |
|-----|---------|------|
| IntelliJ IDEA | Java / Kotlin / general JVM | `intellij-idea` |
| Rider | .NET / C# | `rider` |
| WebStorm | JavaScript / TypeScript | `webstorm` |

```bash
brew install --cask intellij-idea rider webstorm
```

### Memory and plugins

- IntelliJ heap: `-Xmx4096m` in `~/Library/Application Support/JetBrains/IntelliJIdea<version>/idea.vmoptions`. It's a cap, not a reservation.
- Keep the Kotlin plugin enabled in IntelliJ: several projects use `build.gradle.kts`.
- Disable plugins with no matching project (Big Data Tools, Kafka, Jupyter, Kubernetes, PHP, Flutter, Protocol Buffers, Serial Monitor, Mercurial, Subversion, Perforce, JetBrains Academy). Bundled plugins only turn off through `disabled_plugins.txt`; deleting their folder brings back the built-in copy.
- The bundled code-assistant plugins stay off in every IDE.
- Rider: solution-wide analysis is off by default; keep it off on large solutions.
- After an IDE upgrade, delete the old version folders under `~/Library/Application Support/JetBrains` and `~/Library/Caches/JetBrains` (several GB each).

### .NET SDKs

Keep only the SDKs the projects target, newest patch of each (snapshot of 2026-12, bump on each update): `2.1.818` (one `netcoreapp2.1` legacy API), `7.0.410` (net7 projects), `8.0.416` (net8) and the latest (`10.0.100`). Runtimes: newest patch of 2.1, 7, 8, 9 and 10. Older patches live in `/usr/local/share/dotnet/{sdk,shared/*}` and need `sudo` to delete.

---

## 12. VS Code

Installed at `/Applications/Visual Studio Code.app`. The cask links the `code` CLI into `/opt/homebrew/bin`. If it is missing:

```
Cmd+Shift+P → "Shell Command: Install 'code' command in PATH"
```

### Key settings (`~/Library/Application Support/Code/User/settings.json`)

| Setting | Value |
|---------|-------|
| Font | Fira Code, size 18, ligatures enabled |
| Terminal font | 14px, opens in iTerm |
| Theme | Gatito Theme |
| Icon theme | vscode-icons |
| Sidebar | Right side |
| Formatter (JS/TS/HTML/JSON) | Prettier |
| Tab width (Prettier) | 4 |
| Auto save | afterDelay |
| Bracket pair colorization | enabled |
| Claude Code | panel location |
| Java runtimes | `java.configuration.runtimes` maps JavaSE-1.8/17/21/23/24/25 to the Corretto JDKs, 25 by default. The paths are this machine's JDK patch folders: regenerate them from `/usr/libexec/java_home -V` on a new machine |
| Untrusted files | `prompt` |

### Extensions

The full set (98) is tracked as `vscode` entries in `git/Brewfile` and installed by `brew bundle`. Only extensions that match the stack (Java/Spring, .NET, TypeScript/React, Docker, PostgreSQL, OpenAPI) stay; built-in features (tag closing, bracket colors, JSON formatting, image paste) don't get an extension.

```bash
brew bundle install --file=git/Brewfile
```

This installs the whole Brewfile (formulae and casks too), not only the extensions.

> Alternatively, enable **Settings Sync** (`Cmd+Shift+P` → "Settings Sync: Turn On") and sign in with the same GitHub account — extensions, settings, and keybindings will sync automatically.

---

## 13. Terminal Emulators — iTerm2 & Terminal.app

### iTerm2

iTerm2 is the primary terminal emulator (`/Applications/iTerm.app`).

#### Install

Download from https://iterm2.com/ or install via brew:

```bash
brew install --cask iterm2
```

#### Profile settings (Default profile)

| Setting | Value |
|---------|-------|
| Font | MesloLGS NF Regular, 15pt |
| Non-ASCII font | Monaco 12 (disabled — "Use Non-ASCII Font" = off) |
| Bold | enabled |
| Italic | enabled |
| Scrollback lines | 1000 |
| Unlimited scrollback | off |
| Transparency | 0 (opaque) |
| Theme | Dark — 16 ANSI colors + background/foreground/cursor customized |

> The font must be installed first — it comes from the `font-meslo-for-powerlevel10k` brew cask.

#### Restore settings

The color/font/behavior subset of the Default profile is tracked at `iterm2/dynamic-profile.json` (colors, ANSI palette, font, ligatures, scrollback — window position and other machine-local noise excluded on purpose). Copy it into iTerm2's Dynamic Profiles folder and it shows up as a selectable profile automatically, no plist surgery required:

```bash
mkdir -p ~/Library/Application\ Support/iTerm2/DynamicProfiles
cp iterm2/dynamic-profile.json ~/Library/Application\ Support/iTerm2/DynamicProfiles/dev-setup.json
```

Then in iTerm2: **Preferences → Profiles**, select **dev-setup**, and **Other Actions → Set as Default**.

Alternative for a full 1:1 clone (not used here — see note below): **Preferences → General → Preferences → Load preferences from a custom folder**, pointed at a synced folder.

### Terminal.app

Apple's built-in terminal (`/Applications/Utilities/Terminal.app`). Not the daily driver, but kept in sync as a fallback (e.g. before iTerm2 is installed on a fresh machine, or when iTerm2 is unavailable).

#### Restore settings

```bash
terminal/apply-terminal-theme.sh
```

Sets the **Basic** profile's font (MesloLGS NF, 15pt), background/text/cursor colors to match iTerm2's dark theme, and makes it the default + startup profile.

> **Known limitation:** Terminal.app's AppleScript API only exposes 4 color properties (background, normal text, bold text, cursor) — not the 16 ANSI colors. So the 16-color palette stays macOS default, and colored `ls`/`git`/p10k output won't match iTerm2 exactly. A pixel-perfect match would need a `.terminal` file import or hand-written NSKeyedArchiver `NSColor` blobs in the plist — not worth it for a fallback terminal.

### iTermAI

A companion AI assistant window that runs alongside iTerm2. Installed separately as `/Applications/iTermAI.app` (v1.1). Config lives at `~/.config/iterm2/` (symlinked to `~/Library/Application Support/iTerm2`).

Download from https://iterm2.com/ — iTermAI ships as a separate download from the main iTerm2 app. No additional configuration needed beyond install.

---

## 14. macOS Apps & System Config

### System Preferences

All commands below can be run as a block on a new machine to restore settings. Requires logging out or killing the relevant process (noted inline) to take effect.

#### Appearance

```bash
# Dark mode
defaults write NSGlobalDomain AppleInterfaceStyle -string "Dark"

# Graphite highlight color
defaults write NSGlobalDomain AppleHighlightColor -string "0.847059 0.847059 0.862745 Graphite"

# Always show scrollbars
defaults write NSGlobalDomain AppleShowScrollBars -string "Always"

# Show all file extensions in Finder
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
```

#### Trackpad

```bash
# Disable tap to click
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool false

# Tracking speed (0–3, default 1 — set to 0.875, slightly below medium)
defaults write NSGlobalDomain com.apple.trackpad.scaling -float 0.875

# Disable natural (reverse) scrolling
defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false

# Click pressure: medium (0 = light, 1 = medium, 2 = firm)
defaults write com.apple.AppleMultitouchTrackpad FirstClickThreshold -int 1
defaults write com.apple.AppleMultitouchTrackpad SecondClickThreshold -int 1
```

#### Keyboard

```bash
# Key repeat rate: 2 (fastest usable — range 1–15, lower = faster)
defaults write NSGlobalDomain KeyRepeat -int 2

# Delay before repeat starts: 15 (short — range 15–120, lower = shorter)
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Disable auto-correct, smart quotes, smart dashes
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false
```

#### Finder

```bash
# Show path bar and status bar
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true

# Default view: list view
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"

# New Finder windows open to home folder
defaults write com.apple.finder NewWindowTarget -string "PfHm"
defaults write com.apple.finder NewWindowTargetPath -string "file://${HOME}/"

killall Finder
```

#### Dock

```bash
# Left side, auto-hide, size 66, hide recent apps
defaults write com.apple.dock orientation -string "left"
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 66
defaults write com.apple.dock show-recents -bool false

killall Dock
```

#### Mission Control

```bash
# Don't rearrange Spaces based on recent use
defaults write com.apple.dock mru-spaces -bool false

# When switching to an app, switch to its Space
defaults write NSGlobalDomain AppleSpacesSwitchOnActivate -bool true

killall Dock
```

#### Accessibility

```bash
# Reduce motion (disables parallax and animated transitions)
defaults write com.apple.universalaccess reduceMotion -bool true

# Reduce transparency (solid backgrounds in menu bar, Dock, sidebars)
defaults write com.apple.universalaccess reduceTransparency -bool true
```

#### Energy

```bash
# Never sleep (display and system) — useful on a MacBook used as desktop
sudo pmset -a sleep 0
sudo pmset -a displaysleep 0
sudo pmset -a disksleep 10
sudo pmset -a powernap 1
```

> These settings are machine-state only and don't persist to a plist — re-run `pmset` after setup.

#### Mouse

```bash
# Tracking speed
defaults write NSGlobalDomain com.apple.mouse.scaling -float 1

# Disable natural scrolling for mouse (already disabled via trackpad setting above)
defaults write NSGlobalDomain com.apple.swipescrolldirection -bool false
```

---

### Displays

| Display | Resolution | Notes |
|---------|-----------|-------|
| Primary | 1920 × 1080 (1080p) | Main display |
| Secondary | 1080 × 1920 (portrait) | Rotated secondary monitor |

---

### Menu Bar Apps

#### Itsycal `v0.15.14` — `brew install --cask itsycal`

Compact calendar in the menu bar. Replaces the system clock date display.

| Setting | Value |
|---------|-------|
| Show day of week in icon | yes |
| Show month in icon | yes |
| Show events | 7 days ahead |
| Icon type | date-based |

No restore command needed — configure manually after install. Connect calendars via System Settings → Internet Accounts.

#### Stats `v3.0.20` — `brew install --cask stats`

System resource monitor in the menu bar. Launch at login enabled, telemetry disabled.

**Enabled modules and widgets:**

| Module | Widget |
|--------|--------|
| CPU | mini |
| RAM | mini |
| Disk | mini |
| Network | speed |
| Battery | battery + mini |

Battery low-level notification is active. No high-level notification set. Configure by opening Stats → each module's settings panel.

---

### Window Management & Clipboard

#### Rectangle `v2.0.3` — `brew install --cask rectangle`

Keyboard-driven window snapping and tiling.

| Setting | Value |
|---------|-------|
| Launch at login | yes |
| `allowAnyShortcut` | true |
| `alternateDefaultShortcuts` | true — uses Spectacle-compatible shortcuts |
| `moveCursorAcrossDisplays` | true |
| `hideMenubarIcon` | true |
| Double-click title bar | maximize |
| Auto-update | enabled |

Apply with:

```bash
defaults write com.knollsoft.Rectangle allowAnyShortcut -bool true
defaults write com.knollsoft.Rectangle alternateDefaultShortcuts -bool true
defaults write com.knollsoft.Rectangle moveCursorAcrossDisplays -bool true
defaults write com.knollsoft.Rectangle launchOnLogin -bool true
defaults write com.knollsoft.Rectangle hideMenubarIcon -bool true
```

#### Maccy `v2.5.1` — `brew install --cask maccy`

Clipboard history manager. Popup shortcut: `Cmd+Shift+V`.

| Setting | Value |
|---------|-------|
| Launch at login | yes |
| Popup shortcut | `Cmd+Shift+V` |
| Paste by default | yes (single click pastes) |
| Remove formatting by default | yes |
| Show search bar | yes |
| Show title | yes |
| Show footer | yes |
| Suppress clear alert | yes |
| Show in status bar | no (icon hidden) |
| Supported types | plain text, images (PNG/TIFF), HTML, RTF, file URLs |
| Ignored types | 1Password, KeeWeb, TypeIt4Me (password manager clipboards) |

> Maccy runs in a sandbox container, so `defaults write org.p0deje.Maccy` from the terminal has no effect. Set the values above in Maccy → Settings.

---

### App Maintenance

#### AppCleaner `v3.6.8` — `brew install --cask appcleaner`

Removes apps and all their associated files (preferences, caches, support files). Enable **SmartDelete** in Preferences to automatically prompt for cleanup whenever you drag an app to the Trash.

No automated config — open the app, go to Preferences → SmartDelete → enable.

---

### Developer Tools

#### Postman `v12.30.0` — `brew install --cask postman`

API development and testing client. Collections and environments sync automatically through a Postman account — sign in after install to restore workspaces.

#### Postman CLI `v1.74.0` — `curl -o- "https://dl-cli.pstmn.io/install/unix.sh" | sh`

Command-line runner for collections. Installs to `/usr/local/bin/postman`; `setup.sh` installs it when missing.

#### SonarQube CLI `v1.10.0` — `curl -o- https://raw.githubusercontent.com/SonarSource/sonarqube-cli/refs/heads/master/user-scripts/install.sh | bash`

Installs the `sonar` binary in `~/.local/share/sonarqube-cli/bin`, added to `PATH` in `~/.zshrc`. Authenticate with `sonar auth login`.

#### DBeaver Community `v26.2.2` — `brew install --cask dbeaver-community`

Universal database GUI. Supports PostgreSQL, MySQL, SQLite, Oracle, SQL Server, and more.

Config and connection data live at `~/Library/DBeaverData/workspace6/`. No automated restore — reconnect to databases manually after install. Connection passwords are stored in the system keychain.

Performance: raise the heap to `-Xmx2048m` in `/Applications/DBeaver.app/Contents/Eclipse/dbeaver.ini` (every DBeaver update resets it). On remote PostgreSQL connections over VPN turn off **Show all databases**, so connecting doesn't open one connection per database.

#### Redis Insight `v3.8.0` — `brew install --cask redis-insight`

Redis GUI for browsing keys, running commands, and profiling. Config at `~/Library/Application Support/RedisInsight/config.json`.

| Setting | Value |
|---------|-------|
| Window size | 1300 × 860 px |

Databases are stored in the app's internal config — re-add connections manually after install.

#### Obsidian `v1.14.4` — `brew install --cask obsidian`

Markdown-based knowledge management and note-taking. Vaults are plain folders of `.md` files — back them up separately (e.g., iCloud, Dropbox, or a dedicated git repo). No Obsidian-specific config to restore beyond re-opening the vault folder.

#### Sublime Text `Build 4215` — `brew install --cask sublime-text`

Lightweight editor used for quick file viewing and edits that don't warrant opening a full IDE. No custom packages installed — used out of the box.

#### KeyStore Explorer `v5.7.0` — `brew install --cask keystore-explorer`

GUI for managing Java keystores, truststores, and certificates (JKS, PKCS12). No config to restore — open `.jks` / `.p12` files directly.

#### GitHub Desktop `v3.6.6` — `brew install --cask github`

Git GUI for visual diffs, branch management, and PR workflows. Sign in with GitHub account after install to restore repository access.

#### aws-vault — `brew install --cask aws-vault-binary`

Stores AWS credentials in the macOS Keychain instead of plaintext `~/.aws/credentials`, and vends temporary session credentials to the shell on demand. `~/.aws/config` only holds profile names/regions (no secrets) but isn't tracked in this repo — profile names are environment-specific. Re-create profiles with `aws-vault add <profile>` after install.

#### CodexBar — `brew install --cask codexbar`

Menu bar usage tracker for AI coding CLI token spend. No config to restore — connects to local tool state automatically.

#### Handy — `brew install --cask handy`

Push-to-talk speech-to-text. No config to restore — set the trigger hotkey once from its menu bar preferences after install.

---

### Communication

| App | Version | Install | Notes |
|-----|---------|---------|-------|
| Zoom | 7.2.1 | `brew install --cask zoom` | Work video calls |
| Microsoft Teams | 26225.1708 | `brew install --cask microsoft-teams` | Work meetings — needs `sudo` (pkg installer), can't run headless |
| Mattermost | 6.3.0 | `brew install --cask mattermost` | Team chat — metrics and error reporting off (`enableMetrics`, `enableSentry` in `config.json`) |

---

### Remote Access

| App | Version | Install | Notes |
|-----|---------|---------|-------|
| OpenVPN Connect | 3.8.2 | `brew install --cask openvpn-connect` | VPN — needs `sudo` (pkg installer); import `.ovpn` profile after install |
| Windows App | 11.4.3 | `brew install --cask windows-app` | Microsoft Remote Desktop — needs `sudo` (pkg installer); add PC connections manually |
| RealVNC Connect Viewer | 8.5.0 | `brew install --cask realvnc-connect-viewer` | Needs `sudo` (pkg installer) — remote desktop viewer |

---

### Media

| App | Version | Install | Notes |
|-----|---------|---------|-------|
| VLC | 3.0.24 | `brew install --cask vlc` | Universal media player |

---

### Other Utilities

#### macOS InstantView `v3.24` — `brew install --cask instantview`

Display management driver for SMI (Silicon Motion) external displays. Enables extended/mirror mode for monitors connected over USB-C/DisplayLink. No configuration needed beyond connecting the display.

#### iTermAI `v1.1` — `brew install --cask itermai`

Standalone AI assistant window that integrates with the iTerm2 terminal. Installed separately from iTerm2 itself.

#### Pinta `v3.1.2` — `brew install --cask pinta`

Simple raster image editor (similar to MS Paint). Used for quick image annotations and crops. No configuration needed.

#### HiPixel — `brew install --cask hipixel`

Image upscaling tool. No configuration needed — used ad hoc.

#### PokeTokenBar — `brew install --cask chattymin/tap/poke-token-bar`

Menu bar novelty that turns AI coding token usage into a growing Pokémon. No config to restore.

---

### Input Devices

#### Logitech G HUB `v2026.8.1032159` — `brew install --cask logitech-g-hub`

Configuration for Logitech gaming peripherals (mice, macros, RGB) and the C920 webcam. Needs `sudo` (pkg installer). Settings sync to a Logitech account — sign in after install to restore profiles.

Devices: G502 (`g502_spectrum`) and C920 webcam (`c920`).

##### C920 webcam settings (video calls)

| Setting | Value | G HUB card |
|---|---|---|
| Focus | Auto | `DEFAULT_CARD_NAME_WEBCAM_FOCUS_SETTINGS` (default) |
| Crop / zoom | Zoom 100 (no digital crop) | `DEFAULT_CARD_NAME_WEBCAM_CROP_SETTINGS` (default) |
| Exposure | Auto, priority `PRIORITY_FRAME_RATE` | `WEBCAM_PRESET_STREAMING` (changed from default `PRIORITY_EXPOSURE`) |
| Image | Brightness/contrast/saturation/sharpness 128, white balance auto | `DEFAULT_CARD_NAME_WEBCAM_IMAGE_SETTINGS` (default) |

Frame-rate priority keeps 30 fps in a lit room; in a dark room switch Exposure back to the default card. G HUB offers no HDR/RightLight or anti-flicker control for the C920 (only for newer webcams). Resolution is chosen in the calling app (Teams/Zoom/Meet), not in G HUB. On macOS the camera settings are applied by the G HUB agent, so keep G HUB launching at login.

Apply on a new machine, after G HUB has been opened once with the C920 plugged in:

```bash
bash logitech-ghub/apply-c920-settings.sh
```

The script stops G HUB, backs up `~/Library/Application Support/LGHUB/settings.db*` to `~/lghub-backup-<timestamp>/`, reassigns the `CAMERA.c920.*:EXPOSURE_SETTINGS` slot to the built-in C920 `WEBCAM_PRESET_STREAMING` exposure card, verifies the DB (`quick_check`) and relaunches G HUB. It fails without writing if the preset or the slot is missing. Never edit `settings.db` while G HUB is running: the agent rewrites it.

How the DB is laid out: `settings.db` (SQLite, WAL) has one row in `data` (`_id=1`) whose `file` column is the whole settings JSON. `cards.cards[]` holds the presets (`deviceSignature`, `attribute`, `name`, `id`); `profiles.profiles[].assignments[]` maps a device slot (`CAMERA.c920.0.<serial>:EXPOSURE_SETTINGS`) to a card `id`.

##### Troubleshooting: "Something went wrong" on launch

Fix used on 2026-12-17, in this order (each step only if the previous one did not help):

1. Restart every G HUB process, not just the window: `kill $(pgrep -f /Applications/lghub.app)` then `open -a lghub`. `lghub_updater` runs as root and can be left running.
2. Stop Logi Options+ while testing, since both apps claim the same devices: `launchctl bootout gui/$(id -u)/com.logi.cp-dev-mgr` (it comes back at the next login, or with `launchctl bootstrap gui/$(id -u) /Library/LaunchAgents/com.logi.optionsplus.plist`).
3. Reset the user config by moving it aside: `~/Library/Application Support/LGHUB`, `~/Library/Application Support/LGHUBData`, `~/Library/Preferences/com.logi.ghub.ui.plist`.
4. Reinstall (this is what fixed it; the installed `2026.6` build was outdated): `sudo rm -rf /Applications/lghub.app /Library/LaunchAgents/com.logi.ghub.plist /Library/LaunchDaemons/com.logi.ghub.updater.plist`, then `brew reinstall --cask logitech-g-hub` from an interactive terminal (asks for the password). The installer logs to `/Library/Logs/Logi/GHUB/installer/`; its `Failed to load depository ... current.json/next.json/keys.json` errors are normal on a fresh install. Then run the C920 script above.

#### Logi Options+ `v2.7.970334` — `brew install --cask logi-options+`

Configuration for standard Logitech mice/keyboards (button remapping, gestures, flow between devices). Needs `sudo` (pkg installer). Replaces the older "Logi Options" (no +) app — settings don't carry over automatically, reconfigure after install.

---

### Time Machine — `asimov`

`asimov` automatically excludes development dependency directories (`node_modules`, `.build`, virtual envs, etc.) from Time Machine backups. Runs daily as a user-level LaunchAgent.

```bash
brew install asimov

# Copy the LaunchAgent plist (from this repo: launchagents/homebrew.asimov.plist)
cp launchagents/homebrew.asimov.plist ~/Library/LaunchAgents/homebrew.asimov.plist
launchctl load ~/Library/LaunchAgents/homebrew.asimov.plist
```

> `sudo brew services start asimov` fails on macOS Sequoia (bootstrap domain error). The user-level LaunchAgent approach works without sudo.

### Daily brew upgrade

A second user-level LaunchAgent runs `brew upgrade` daily at 13:00 (log in `/tmp/brew-upgrade.log`):

```bash
cp launchagents/com.atilio.brew-upgrade.plist ~/Library/LaunchAgents/com.atilio.brew-upgrade.plist
launchctl load ~/Library/LaunchAgents/com.atilio.brew-upgrade.plist
```

---

### Minikube

Local Kubernetes for development. Installed via brew, configured with a single `minikube` cluster context.

```bash
brew install minikube kubernetes-cli
minikube start
```

The kubectl context is named `minikube` and is set as the current context automatically on first start.

---

## 15. Claude Code

### Install

```bash
brew install --cask claude-code
# or via npm:
npm install -g @anthropic-ai/claude-code
```

### How the config is installed: symlinks

Everything in `claude/` is the source of truth. `setup.sh` links each item into `~/.claude/`, so any change made on the machine lands directly in this repo and is versioned. The exception is `settings.json`: Claude Code and plugins rewrite it, so the live file stays in `~/.claude/` and this repo keeps a copy that is refreshed by hand (see below).

| `~/.claude/` | → `claude/` in this repo |
|---|---|
| `CLAUDE.md` | Global rules (behavior, scope, commits, editing safety, code style) |
| `RTK.md` | RTK usage, imported from `CLAUDE.md` |
| `settings.json` (copy, not a link) | Model, permissions, hooks, plugins, statusline, autoMode |
| `statusline-command.sh` | Custom status line |
| `rules/` | Rules loaded every session |
| `hooks/` | Hook scripts referenced from `settings.json` |
| `commands/` | Slash commands (`/plan`, `/skill-create`) |
| `code-review-graph/languages.toml` | Registers markdown so `.vscode/*.md` docs get indexed |

**Refreshing the `settings.json` copy:** after changing settings, run the `sync-configuration` skill, or by hand:

```bash
cp ~/.claude/settings.json ~/Projects/Personal/dev-setup/claude/settings.json
rg -n -i '\.corp\.|\.internal\b|\.elb\.|amazonaws\.com|ghp_|ctx7sk|sk-ant-|Bearer ' ~/Projects/Personal/dev-setup/claude/settings.json   # must print nothing
```

### Global config — `~/.claude/CLAUDE.md`

General rules: no AI mentions in any output, confirmation before destructive commands, reply in the user's language, scope discipline, commit workflow (always via `/commit-message`, never commit or push without explicit per-commit authorization), editing safety for accented text, and code style (project architecture first, otherwise the simplest solution; strict comment rules). The project-level `CLAUDE.md` lives at `.vscode/CLAUDE.md` in each repo.

### RTK (Rust Token Killer) — `~/.claude/RTK.md`

RTK is a CLI proxy that filters command output before it reaches Claude. A `PreToolUse` hook rewrites Bash commands (`git status` → `rtk git status`). Useful commands: `rtk gain`, `rtk discover`, `rtk proxy <cmd>`.

### Settings — `~/.claude/settings.json`

- `permissions.allow` — read-only tools, safe git commands (never `git commit`/`git push`: an allow rule skips the auto mode classifier, so the commit rule in `autoMode` would never run), `mkdir`, `wc`, writes under `.vscode/temporary/` (for background subagents), rtk, file-stash, context-mode and code-review-graph overview tools
- `permissions.deny` — secrets (`~/.ssh`, `~/.aws`, `.env`, keys), history rewrites, discarding work, deleting refs, `rm -rf`, `sudo`, package publishing
- `enableAllProjectMcpServers: false` — a project `.mcp.json` needs approval the first time
- `deniedMcpServers` — claude.ai connectors not used from Claude Code (they stay on the web). Atlassian runs as a user-scope MCP on the v2 endpoint instead: `claude mcp add --transport http --scope user atlassian https://mcp.atlassian.com/v2/mcp`, then authenticate with `/mcp`
- `autoMode` — generic environment rules for auto mode (production = anything named `prod`, protected IaC scopes, no commit/push without authorization, local dev containers are local work); no organization-specific hosts or paths
- `attribution: false` — no Co-Authored-By trailer or PR footer
- `hooks.*` — see below
- `enabledPlugins` + `extraKnownMarketplaces` — caveman, ponytail, context-mode, token-optimizer
- `skillOverrides` — turns off plugin skills that are never used (they load into every session)
- `env.CLAUDE_CODE_SUBAGENT_MODEL: sonnet` — default for agents without a `model`; built-in Explore/Plan ignore it
- `model`, `advisorModel`, `env`, `tui`, `autoCompactEnabled`, `feedbackDrafts: "off"` — session behavior
- `cleanupPeriodDays: 1095` — keeps transcripts for 3 years (used by claude-code-stats)
- `env.PONYTAIL_SUBAGENT_MATCHER` — ponytail rules only go to code-writing subagents, not to read-only ones like Explore

Hook commands use `$HOME` (they run through `sh -c`) and permission rules use `~/`, so `settings.json` needs no path edits on another machine. The optional `env.SKILL_SOURCES` and `env.SETUP_BACKLOG` stay out of the repo copy; add them by hand where they apply.

### Status Line — `~/.claude/statusline-command.sh`

Shows model, context usage, session cost, total tokens, session duration and lines changed.

### Hooks — `~/.claude/hooks/`

| Hook | Event | What it does |
|---|---|---|
| `pre-bash.sh` | PreToolUse — Bash | Blocks destructive commands (history rewrites, `rm -rf`, `sudo`, destructive SQL, `curl \| sh`) and shell readers (`cat`, `rg`, `cp`, ...) on `.env`, keys, `~/.ssh` and `~/.aws` |
| `prefer-search-tools-guard.sh` | PreToolUse — Bash | Blocks an unbounded `find /`; `grep` passes because rtk rewrites it to an output as compact as `rtk rg` |
| `strip-quoted.sh` | helper | Removes quoted text and heredoc bodies, and splits chained commands, so the two guards above only check what actually runs |
| `code-review-graph-guard.sh` | PreToolUse — Glob/Grep/Bash | Blocks Glob/Grep when the repo has a code-review-graph database; blocks Bash `rg`/`grep`/`fd`/`find` until a graph tool has been used in the session, except when every absolute/`~` path in the command points outside the repo or the search is limited to prose/config files (`-t md`, `-g '*.yml'`) |
| `code-review-graph-mark.sh` | PostToolUse — `mcp__code-review-graph__*` | Records that the graph was consulted, which unlocks Bash `rg`/`grep`/`fd`/`find` for the session |
| `context7-reminder.sh` | UserPromptSubmit | Injects a Context7 reminder when the prompt names a library/framework/SDK and asks a how-to/config/migration/version/API question |
| `file-stash-guard.sh` | PreToolUse — Read | Lets every Read through; the first full Read of each file adds a reminder to explore with file-stash |
| `pre-websearch.sh` | PreToolUse — WebSearch | Asks for approval showing the query (main session only; subagents pass) |
| `post-edit-encoding.sh` | PostToolUse — Edit/Write | Warns if a file stops being UTF-8 (protects accents) |
| `context-mode-cache-heal.mjs` | SessionStart | Re-links a broken context-mode plugin cache path |
| `session-start-tool-reminders.sh` | SessionStart | code-review-graph reminder when the repo has a graph |
| `test-hooks.sh` | manual | Self-check for the Bash guards, the graph guard and the Context7 reminder: `bash ~/.claude/hooks/test-hooks.sh` |

#### Third-party tool hooks (not provisioned by this repo)

`settings.json` also wires most hook events to tools installed independently of `setup.sh`:

- `~/.config/iterm2/cc-status` — iTerm2 session status
- Notification `permission_prompt` → `curl` to `http://localhost:4444/api/hooks/notification` — shows pending permission prompts in Agent Village Factory, an optional local app that displays running coding sessions. The whole notification is sent (it can include commands and paths), only to localhost; fails silently in 2 s when the app is not running

If a tool is not installed, its hook is a no-op.

### Rules — `~/.claude/rules/`

| File | Purpose |
|------|---------|
| `tools.md` | code-review-graph, file-stash, model routing and the tool-priority list |
| `coding-style.md` | Size limits, error handling, input validation, pre-commit security checks |

### Commands — `~/.claude/commands/`

| Command | Purpose |
|---------|---------|
| `/plan` | Restate requirements, risks and phases; wait for confirmation before editing |
| `/skill-create` | Extract coding patterns from git history into a `SKILL.md` |

### Skills / Plugins

**Marketplace plugins** — installed via the Claude Code plugin system (entries already in `settings.json`):

| Plugin | Key | Skills |
|--------|-----|--------|
| context-mode | `context-mode@context-mode` | Context optimization and token savings |
| token-optimizer | `token-optimizer@alexgreensh-token-optimizer` | Token usage tracking and auditing |
| caveman | `caveman@caveman` | Terse response-compression persona |
| ponytail | `ponytail@ponytail` | Lazy/minimal-diff engineering persona |

**Personal skills** — stored at https://github.com/atilio-ts/claude-skills, cloned to
`~/Projects/Personal/claude-skills/` and symlinked into `~/.claude/skills/`:

- `claude-docs` — creates or audits a project's Claude Code docs (`.vscode/CLAUDE.md` index + `.vscode/docs/`)
- `commit-message` — generates conventional commit messages reading git diff and project history
- `custom-init` — bootstraps a new project with file-stash + code-review-graph
- `estimate` — technical analysis and effort estimation (Spanish/English)
- `new-skill` — creates or updates a skill following the repo's conventions
- `readme-generator` — generates README files from project context
- `reporte-proyecto` — weekly project status update (Resumen, Avances, Problemas, Próximos Pasos)
- `rewrite-commits` — rewrites date and/or message of existing commits via git plumbing
- `update-versions` — updates a project to the latest stable versions of everything it pins
- `timesheet` — generates Clockify-format timesheet entries for a day/week/range from Claude Code and omp conversations, git changes or queries (English/Spanish, max 3h per task); ships `scripts/sessions.py`, installed with the skill folder symlink
- `comment-story` — writes follow-up comments for Jira tasks as short plain-language paragraphs
- `user-story` — writes user stories and Jira tasks

**dev-setup project skills** — stored in this repo under `skills/`, discovered from the repo's working directory (NOT symlinked into `~/.claude/skills` — they're project-scoped, only active while working inside this repo):

- `sync-configuration` — syncs live machine config back to this repo (run periodically to keep backup current)
- `install-dev-setup` — interactive step-by-step guide to install this full dev environment on a new machine
- `optimize-setup` — scans every app (editors, IDEs, DBeaver, Docker, Firefox, Spotify, chat apps, SDKs, caches) against what the projects use, cleans it up after approval and backs the result up here
- `llm-council` — 5-advisor council with peer review and chairman verdict (from tenfoldmarc/llm-council-skill)
- `update-repos` — pulls every repo under the given folders, checks that what is installed from them is current, and lists what is left to commit or push. The work runs in `scripts/` (`run.sh`, `pull-all.sh`, `installed.py`, `pending.sh`, `lib.sh`), so its cost doesn't grow with the number of repos. Example: `skills/update-repos/scripts/run.sh ~/Projects/Github`

No dev-setup skill is ever installed globally (not in `~/.claude/skills`, not in omp's `skills.customDirectories`): each global skill adds its description to every session.

#### Reinstall skills on new machine

```bash
# 1. Marketplace plugins (run inside Claude Code or via CLI)
claude plugin install context-mode@context-mode
claude plugin install token-optimizer@alexgreensh-token-optimizer
claude plugin install caveman@caveman
claude plugin install ponytail@ponytail

# 2. Personal skills (clone repo and create symlinks)
git clone https://github.com/atilio-ts/claude-skills ~/Projects/Personal/claude-skills
for skill in ~/Projects/Personal/claude-skills/*/; do
  [ -f "$skill/SKILL.md" ] && ln -sfn "${skill%/}" ~/.claude/skills/"$(basename "$skill")"
done

# Optional: team skills used by the reviewer and implementer agents (review, sec-audit, tdd, tester-pattern).
# setup.sh clones them when the variable is set and warns when they are missing
TEAM_SKILLS_REPO=<git url> ./setup.sh

# 3. Shorten long descriptions
~/Projects/Personal/dev-setup/claude/skill-patches/apply.sh
```

#### Optional skills (install on demand)

Not installed by `setup.sh` or the block above: each linked skill adds its description to every session. Run only the lines you need, then rerun `apply.sh`:

```bash
# Skills CLI skills (installed to ~/.agents/skills, recorded in ~/.agents/.skill-lock.json)
npx -y skills add vercel-labs/agent-skills -g -y -s vercel-react-best-practices
npx -y skills add vercel-labs/skills -g -y -s find-skills
npx -y skills add 0xbigboss/claude-code -g -y -s typescript-best-practices

# Remove again
rm ~/.claude/skills/<name>
npx -y skills remove -g -y -s <name>
```

**Skill description patches** — `claude/skill-patches/<skill>.description` holds a shortened single-line `description:` for skills whose original is long (it loads into every session): `vercel-react-best-practices`, `find-skills`. `claude/skill-patches/apply.sh` rewrites the frontmatter of the installed copy (looks in `~/.claude/skills`, then `~/.agents/skills`; skips skills not installed; idempotent). `setup.sh` runs it after linking skills. **Rerun it after every `npx skills add`/update of those skills**, since an update restores the original description:

```bash
~/Projects/Personal/dev-setup/claude/skill-patches/apply.sh
```

To patch another skill, add `<skill>.description` with the new text on one line. Skills with a multi-line (`>`/`|`) description are rejected.

> `sync-configuration`, `install-dev-setup`, `optimize-setup`, `llm-council` and `update-repos` are not linked into `~/.claude/skills`: `setup.sh` links them into the repo's own `.claude/skills/` and `.omp/skills/` (both excluded locally), so Claude Code and omp only see them while working inside this repo.

> The marketplace and enabledPlugins entries are already in `settings.json` — they will be applied when the file is copied.

### MCP Server — file-stash

**file-stash** is a Claude Code MCP tool that caches file reads by content hash. On repeated reads it returns cached content instead of re-reading from disk, saving significant tokens across sessions.

It is pre-authorized in `settings.json` (`mcp__filestash__read_file`, `mcp__filestash__read_files`, `mcp__filestash__stash_status`, `mcp__filestash__stash_clear`). The MCP server config lives in `~/.claude.json` (not `settings.json`).

Install globally:

```bash
npm install -g file-stash
```

Get the binary path and add it to `~/.claude.json` manually:

```bash
# Print the absolute path to use as "command" below
echo "$(npm prefix -g)/bin/file-stash"
```

The `mcpServers` block in `~/.claude.json`:

```json
"mcpServers": {
  "filestash": {
    "command": "<absolute path printed above>",
    "args": ["serve"],
    "env": {
      "FILESTASH_DIR": ".vscode/file-stash"
    }
  }
}
```

Replace `<username>` and `<version>` with the output of the command above. Restart Claude Code after editing.

**`.vscode/`-scoped stash directory, no patch needed.** Unlike code-review-graph, file-stash needs no source patch at all — `getStashDir()` in the installed package (`agent-file-stash`, `dist/cli.mjs`) already reads `process.env.FILESTASH_DIR ?? ".file-stash"` and resolves it with `path.resolve()` against the server process's `cwd` (the project directory, same `$PWD`-at-startup resolution code-review-graph uses). Setting `FILESTASH_DIR=.vscode/file-stash` once in the global MCP registration above relocates the stash database under `.vscode/` for every project automatically — no separate `.filestash`/`.file-stash` line needed in any project's `.gitignore`, same rationale as the code-review-graph move.

This is a manual, one-time edit to `~/.claude.json` — per the standing rule (see `custom-init`'s Important Notes), tooling never edits that file automatically, only prints instructions. Restart Claude Code after adding the `env` block for it to take effect; existing `.file-stash/` directories at repo roots are stale once this is set and can be deleted (they hold a cache, not anything precious — file-stash rebuilds it from scratch on first read).

> Bug found while auditing this: `custom-init`'s Step 7 (`.gitignore` update) checks for a `.filestash` line (no hyphen), but the tool's real default directory is `.file-stash` (with hyphen) — the two have never matched. Harmless while `.file-stash` sat at the repo root outside `.vscode` (git still ignored it via the literal name once added correctly elsewhere), but worth fixing in `custom-init` regardless, especially now that Step 7 no longer needs a `.filestash`/`.file-stash` entry at all if `FILESTASH_DIR` is set globally.

### MCP Server — code-review-graph (per-project)

`code-review-graph` builds a persistent structural graph of the codebase using Tree-sitter. It provides impact analysis, semantic search, and call-path traversal — use it in any project via the `mcp__code-review-graph__*` tools.

Install:

```bash
pipx install code-review-graph
```

Build the graph, storing everything under `.vscode/` instead of a top-level `.code-review-graph/` (so it rides along with `.vscode` being gitignored — no separate `.code-review-graph` gitignore entry needed):

```bash
code-review-graph build --data-dir .vscode/code-review-graph
```

`--data-dir` is a first-class flag (not a patch) that persists in a machine-wide registry at `~/.code-review-graph/registry.json`, keyed by resolved repo path — set it once per repo and every later `code-review-graph build` / `status` / MCP tool call resolves there automatically, no need to pass the flag again. Claude Code detects the graph automatically via the MCP plugin — no manual `~/.claude.json` entry needed. See the CLAUDE.md rules for usage patterns.

**Doc indexing (`.vscode/` and `temporary/`) — three patches, applied globally.** By default, three things stand between the graph and our per-project docs — `.vscode/*.md` CLAUDE.md docs and `temporary/*.md` scratch analysis notes, both usually gitignored but genuinely useful content:

1. `collect_all_files()` prefers `git ls-files` for file discovery, so any project where these dirs are gitignored (the normal case) never even considers those files as candidates.
2. `.md` isn't a recognized extension at all until a custom language is registered (requires code-review-graph 2.3.6+), and that registration is hardcoded to `<repo_root>/.code-review-graph/languages.toml` — there's no built-in user-level config path.
3. Even the repo-local override in point 2 is hardcoded to the repo root, not `.vscode/` — so a project using `--data-dir .vscode/code-review-graph` for the database would still need a stray `.code-review-graph/languages.toml` sitting outside it.

`setup.sh` patches the installed package for all three, machine-wide, with no per-repo file required:

- `code-review-graph/patch_vscode_docs.py` — `collect_all_files()` always walks `EXTRA_DOC_DIRS = (".vscode", "temporary")` regardless of git tracking status. Idempotently upgrades an already-`.vscode`-only-patched install in place if it encounters one (older machines / earlier runs of this script).
- `code-review-graph/patch_global_languages.py` — `load_custom_languages()` falls back to `~/.claude/code-review-graph/languages.toml` (deployed from `claude/code-review-graph/languages.toml` in this repo) whenever a project has no `languages.toml` of its own. A repo-local file still always wins when present — this is a fallback, not a merge.
- `code-review-graph/patch_config_path.py` — the repo-local override itself moves from `<repo_root>/.code-review-graph/languages.toml` to `<repo_root>/.vscode/code-review-graph/languages.toml`, so it sits next to the database instead of at the repo root.

Together, plus `--data-dir`: any repo with code-review-graph installed and built gets `.vscode/*.md` and `temporary/*.md` docs indexed as markdown automatically, and nothing code-review-graph-related is ever created outside `.vscode/`. Verified on a project with no local `languages.toml` (default data dir) — `markdown` shows in `code-review-graph status` after a rebuild — and on a project with a repo-local `languages.toml` moved into `.vscode/code-review-graph/` with `--data-dir` pointed at the same place (file count rose once `temporary/` walking was added) — an old `.code-review-graph/` left at repo root was just a stale duplicate of an already-current rebuild, safe to delete, nothing lost.

All three patches live in site-packages, not in a config file, so **`pipx upgrade code-review-graph` silently wipes them**. Reapply after every upgrade:

```bash
pipx upgrade code-review-graph
~/Projects/Personal/dev-setup/code-review-graph/apply-patches.sh
```

The apply script is idempotent (safe to run even if already patched) and will fail loudly if code-review-graph's internals change enough that a patch no longer applies cleanly — in that case, diff the new `collect_all_files()` / `load_custom_languages()` / `CONFIG_RELATIVE_PATH` against the ANCHOR/PATCHED blocks in the corresponding `patch_*.py` and update them.

**Per-project override.** `/custom-init` (in `~/Projects/Personal/claude-skills/custom-init/`) still writes an explicit repo-local `.vscode/code-review-graph/languages.toml` for every new project (Step 3b) and builds with `--data-dir .vscode/code-review-graph` — the global fallback above only helps on machines that have these patches applied. Note this repo-local file is **not committed** either, since it lives under gitignored `.vscode/`; it's machine-local like everything else there, and `/custom-init` (or the global fallback) recreates it on any machine that needs it. `languages.toml.template` in this directory is the same content, for manually bootstrapping older projects `/custom-init` hasn't touched. For a project that already has a top-level `.code-review-graph/`, migrate with:

```bash
mkdir -p .vscode/code-review-graph
mv .code-review-graph/languages.toml .vscode/code-review-graph/languages.toml 2>/dev/null  # if present
code-review-graph build --data-dir .vscode/code-review-graph  # rebuilds fresh; old dir is now a stale duplicate
rm -f .code-review-graph/graph.db .code-review-graph/graph.db-shm .code-review-graph/graph.db-wal .code-review-graph/.gitignore
rmdir .code-review-graph
```

Then remove any `.code-review-graph` line from `.gitignore` — it's redundant once everything lives under the already-ignored `.vscode/`.

### Memory System

Claude uses a file-based memory system at `~/.claude/projects/<project-path>/memory/`. Each project gets its own `MEMORY.md` index that is auto-loaded when Claude opens in that directory. Memory entries are markdown files with frontmatter specifying type (`user`, `feedback`, `project`, `reference`).

#### Memory types

| Type | What it stores |
|------|---------------|
| `user` | Who you are — role, skills, preferences, background |
| `feedback` | Corrections you've given Claude — what to do/avoid and why |
| `project` | Ongoing work context, decisions, deadlines, architecture |
| `reference` | Pointers to external systems (Linear boards, Grafana, Slack channels) |

#### Seed user profile on new machine

Create this file immediately after setup so Claude knows who you are in every conversation:

**`~/.claude/projects/-Users-<username>-Projects/memory/MEMORY.md`**
```markdown
# Memory Index

- [user_profile.md](user_profile.md) — Who Atilio is: role, background, tech stack, personal interests
```

**`~/.claude/projects/-Users-<username>-Projects/memory/user_profile.md`**
```markdown
---
name: Atilio's profile
description: Who Atilio is — role, background, skills, and personal interests
type: user
---

**Name**: Atilio José Villalba Giubi (goes by Atilio)
**Location**: Asunción, Paraguay
**Role**: Software Engineer & Architect
**Experience**: 6+ years across fintech, automation, CRM

**Tech stack**: Java/Spring Boot, TypeScript/Node.js, C#/.NET, React, AWS (ECS, Lambda,
CloudWatch), Docker, Kafka, RabbitMQ, Clean/Hexagonal Architecture, Microservices

**Previous companies**: Wind River (remote, US), MicrotechPy, Fiweex, MentorMate

**Personal interests**: Vinyl records, live music/concerts, travel, game development
(hobby since COVID lockdowns)
```

> Adjust the path to match the actual username on the new machine. The path mirrors the filesystem: `/Users/<username>/Projects` → `-Users-<username>-Projects`.

#### Global feedback to recreate

These feedback memories apply broadly and should be seeded manually or will rebuild naturally over time:

- **No AI attribution** — never include Co-Authored-By, Claude, AI, LLM in any output
- **file-stash first** — always use file-stash `read_file` MCP tool instead of built-in Read tool for file reads (saves tokens via hash-based caching)
- **code-review-graph before search** — when `.code-review-graph/` or `.vscode/code-review-graph/` exists in a project, use `mcp__code-review-graph__*` tools to navigate instead of Glob/Grep
- **Concise responses** — lead with action, no preamble, no trailing summary of what was just done
- **No unsolicited docs** — never create README or documentation files unless explicitly asked

### Preferences & Behavior (learned across sessions)

- Write all code and commits **as a human developer** — never reference AI tools
- Follow **SOLID** and clean code principles; avoid over-engineering
- No excessive comments — only comment truly non-obvious logic
- Prefer **editing existing files** over creating new ones
- Never create documentation files unless explicitly asked
- Responses should be **concise and direct** — lead with the action, skip preamble
- Never summarize what was just done at the end of a response
- Always read `git log` before writing commit messages

---

## 16. Spicetify

Spicetify is a CLI tool that customizes the Spotify client (themes, extensions, custom apps). It's installed via brew and runs on top of the Spotify desktop app.

### Install

```bash
brew install spicetify-cli
# Then apply (Spotify must be installed first):
spicetify backup apply
```

### Current config (`~/.config/spicetify/config-xpui.ini`)

| Setting | Value |
|---------|-------|
| Theme | none |
| Custom apps | `marketplace` |
| Inject CSS | disabled |
| Replace colors | disabled |
| Inject theme JS | disabled |
| Experimental features | disabled |
| Sentry / UI logging | disabled |

Kept minimal on purpose: themes and custom apps slow Spotify down. Spotify's cache is capped at 1 GB with `storage.size=1024` in `~/Library/Application Support/Spotify/prefs` (edit with Spotify closed).

Restore on new machine:

```bash
# 1. Install Spotify first, then:
brew install spicetify-cli
spicetify backup apply

# 2. Install Spicetify Marketplace (provides the marketplace theme + app):
curl -fsSL https://raw.githubusercontent.com/spicetify/marketplace/main/resources/install.sh | sh

# 3. Re-apply
spicetify apply
```

### Usage

```bash
spicetify apply      # apply changes after editing config
spicetify restore    # revert to stock Spotify
spicetify upgrade    # update spicetify itself
```

> After every Spotify update run `spicetify clear && spicetify backup apply`. A plain `backup apply` fails because the stored backup belongs to the previous Spotify version.

---

## 17. Claude Code Stats

A local analytics tool that parses Claude Code session transcripts and generates an interactive HTML dashboard showing usage, token consumption, and hypothetical API costs. Runs as a background cron job, updating every 10 minutes.

**Repo:** https://github.com/AeternaLabsHQ/claude-code-stats

### Install

```bash
git clone https://github.com/AeternaLabsHQ/claude-code-stats.git ~/Projects/Github/claude-code-stats
cd ~/Projects/Github/claude-code-stats
```

No external dependencies — Python 3.10+ (standard library only; uses `X | None` union type syntax, which fails on macOS's stock `/usr/bin/python3`).

### Configure

```bash
cp config.example.json config.json
```

Edit `config.json` to set your subscription plan details:

```json
{
  "language": "en",
  "plan_history": [
    {
      "plan": "Max",
      "start": "2026-01-23",
      "end": null,
      "cost_eur": 87.61,
      "cost_usd": 93.00,
      "billing_day": 23
    }
  ]
}
```

- `end: null` means the plan is currently active
- `billing_day` defines the cost cycle boundary (day of month billing resets)
- `migration` block available to import data from a previous machine (see repo README)

> ⚠️ The dashboard contains sensitive data (conversations, file paths, source code). Keep `public/` local — do not deploy or share it.

### Run manually

```bash
python3 extract_stats.py
open public/index.html
```

### Automate with cron

```bash
crontab -e
```

Add (use the full path to a Python 3.10+ interpreter — cron runs with a minimal `PATH` that resolves to the old system `/usr/bin/python3` otherwise, which crashes with `TypeError: unsupported operand type(s) for |: 'types.GenericAlias' and 'NoneType'`):

```
*/10 * * * * cd $HOME/Projects/Github/claude-code-stats && /opt/homebrew/bin/python3 extract_stats.py 2>&1 >> update.log
```

This keeps the dashboard up to date in the background. Open `public/index.html` in any browser to view — it reads `dashboard_data.json` which is regenerated on each run.

> If this ever misfires silently again: failures land as local mail (`mail -H` at the shell, or `cat /var/mail/$USER`), not anywhere visible in Claude Code or the dashboard itself.

### Pixel Agents

Pixel art office in the browser where each Claude Code session shows up as an animated character. Standalone CLI, no VS Code extension.

**Repo:** https://github.com/pixel-agents-hq/pixel-agents

```bash
/opt/homebrew/bin/npm install -g pixel-agents
pixel-agents          # alias for: pixel-agents --port 3100 (shell/zshrc)
```

It binds to `127.0.0.1` by default; the fixed port keeps the tokened URL stable for a bookmark. Never start it with `--host 0.0.0.0`: the office includes a terminal on this machine.

Settings live in `~/.pixel-agents/config.json` and the office layout (custom views, furniture, Areas) in `~/.pixel-agents/layout.json`. Both are copied from `pixel-agents/` by `setup.sh` when absent, and `sync-configuration` copies them back. `layout.json` only exists after the layout is edited. Settings are stored per host (`standalone` for the CLI, `vscode` for the extension); top-level keys are dropped by the app. Tracked settings:

| Setting | Value | Why |
|---------|-------|-----|
| `standalone.watchAllSessions` | `true` | Sessions run from many repos, not one workspace |
| `standalone.permissionMode` | `auto` | Agents launched from the office use auto mode; never `skip` |
| `standalone.soundEnabled` | `true` | Chime when an agent finishes or waits for input |

Leave **Usage Bars** off: turning it on wraps the custom `statusLine`. On first launch approve **Instant Detection (Hooks)** in Settings; the app writes its hooks into `~/.claude/settings.json` with absolute paths, so the sync strips them from the repo copy.

---

## 18. opencode

An alternative terminal-based AI coding CLI, used alongside Claude Code. Config lives at `~/.config/opencode/` and mirrors the same caveman-plugin setup used in Claude Code (`caveman` skills/commands/agents — see section 15).

**Install:**

```bash
brew install opencode
```

### Config

Tracked in this repo at `opencode/`, mirroring the Claude Code setup (section 15):

- `opencode.json` — MCP servers `filestash` (`agent-file-stash serve`, `FILESTASH_DIR=.vscode/file-stash`), `code-review-graph` and `context7` (remote, key via `{env:CONTEXT7_API_KEY}` — export it in the shell); `permission` block with the same bash allow/deny lists and sensitive-file read denies as Claude Code; `instructions` loading `rules/*.md`; plugins `caveman`, `safety-guards`, `@dietrichgebert/ponytail` and `context-mode` (npm, installed by opencode on start); `permission.edit`/`write` and `websearch` set to `ask`; `compaction.auto` off (manual `/compact`).
- `AGENTS.md` — user rules (caveman block + the global rules from `claude/CLAUDE.md`); `rules/` — `tools.md` (adapted to opencode MCP tool names), `coding-style.md`, `context7.md`.
- `commands/` — `/plan`, `/skill-create`, `/coderabbit-review` plus the caveman commands; `agents/` — cavecrew agents.
- `plugins/postman.ts` — re-exports the Postman plugin cloned at `~/.config/opencode/postman-plugin` (`setup.sh` clones `postmanlabs/postman-plugin` when missing).
- `plugins/safety-guards.js` — port of the `pre-bash` (destructive-command guard, rg/fd preference), `post-edit-encoding`, `code-review-graph-guard` (blocks glob/grep when a graph exists, and bash `rg`/`fd`/`find` until a `code-review-graph_*` tool has been used in the session, unless the command targets paths outside the repo) and `file-stash-guard` (deny-once on `read`) hooks via `tool.execute.before/after`.
- `skills/` — caveman skills and the CodeRabbit `code-review` skill tracked; personal skills are not copied or linked: opencode already reads `~/.claude/skills`, which `setup.sh` populates.

Not tracked: `node_modules/`, lockfiles (`bun.lock`, `package-lock.json` — regenerate with `bun install`), and `.caveman-opencode-ownership.json` (regenerates itself on first run).

Not portable: `token-optimizer` has no opencode version; the `rtk` rewrite hook is Claude-specific (`rtk init -g --opencode` installs the opencode equivalent); statusline and the other Claude hooks (session reminders, file-stash/graph guards) have no equivalent.

### RTK

`plugins/rtk.ts` rewrites shell commands through `rtk`. It was generated with `rtk init -g --opencode` and is tracked here, so `setup.sh` restores it with the rest of the config.

### Restore

```bash
mkdir -p ~/.config/opencode
cp -r opencode/* ~/.config/opencode/
cd ~/.config/opencode && bun install
```

---

## 19. omp

Another terminal-based AI coding agent (`brew install can1357/tap/omp`), set up to behave like the Claude Code setup (section 15) while running different models per role. Config home is `~/.omp/agent/`; omp's own state (`agent.db`, sessions, models cache, `memories/`, `config.yml.lock`) is not tracked. Log in once per provider with `omp login` (anthropic via subscription, opencode-go, deepseek); the settings only reference env vars, no keys.

Tracked at `omp/`:

- `config.yml` — copied, not linked (omp rewrites it). `modelRoles` (Opus for `plan`/`slow`/`advisor`, Sonnet for `default`, `deepseek-v4-pro` for `task`/`review`, `deepseek-v4-flash` for `smol`/`tiny`/`commit`/`memory`) with `retry.fallbackChains` to OpenCode Go or Sonnet; `tools.approvalMode: write` plus `tools.approval` (read-only MCP tools, `read`/`grep`/`glob`/`find` allowed, `web_search` and `eval` prompt); `bash.patterns` with the same deny list and read-only allow list as Claude Code, plus `prompt` for `git commit*`/`git push*` and their `rtk ` forms (the approval gate sees the command after `rtk rewrite`); `skills.customDirectories` pointing at the skill repos instead of `~/.claude/skills`; `task.agentModelOverrides` so Claude-style project agents (`model: sonnet`) run on the `@task`/`@review` roles; `memory.backend: local` with `autolearn` off; a custom `statusLine` (model, mode, path, git and subagents on the left; context, tokens, cost and time on the right) without the pi logo or extension badges.
- `mcp.json` — copied. `filestash`, `code-review-graph`, `context7` (key from `${CONTEXT7_API_KEY}`) and `context-mode` (runs the bundle from the installed plugin, `node ${HOME}/.omp/plugins/node_modules/context-mode/server.bundle.mjs`).
- `plugins.txt` — marketplaces and plugins `setup.sh` installs: `ponytail`, `coderabbit`, `context-mode`, `token-optimizer` and, through its own installer, `caveman` (single source of the caveman rules, so `AGENTS.md` has no inline block).
- `AGENTS.md`, `WATCHDOG.md`, `instructions/`, `commands/`, `rules/` — symlinked into `~/.omp/agent/`. `AGENTS.md` is a manual port of `claude/CLAUDE.md` plus the safety boundaries and working preferences taken from the Claude memories; when the global rules change in one, diff both. In project docs `mcp__x__y` means the omp tool `mcp__x_y`. `rules/` holds omp rules that fire on the model's output (`no-ai-mentions`, `no-broken-accents`, `no-step-comments`); `WATCHDOG.md` lists what the watchdog should flag.
- `extensions/` — `rtk.ts` (rewrites shell commands through `rtk`, generated with `rtk init -g --agent omp`), `safety-guards.ts` (port of the Claude guards: destructive commands, `grep`/`find /`, sensitive paths in every tool and in `bash` readers and `eval`, code-review-graph guards (Glob/Grep always, Bash `rg`/`fd`/`find` until the graph is used) and file-stash guard, UTF-8 warning; it also sees the `rtk`-rewritten command) and `project-context.ts` (injects `.vscode/CLAUDE.md`, the code-review-graph and Context7 reminders and the Claude memory index of the project). The three are symlinked file by file. `agent-file-stash.ts` is written by its own tool (`agent-file-stash init --hooks`) and is not tracked.
- Skills come from `skills.customDirectories` (the skill repos), `~/.agents/skills` and the plugins; the `opencode/skills/*` copy is gone. Project agents need `.omp/agents -> ../.vscode/.claude/agents` (created by the `custom-init` skill, `.omp/` excluded locally). omp does not read `~/.claude` (`enabledProviders` stays empty on purpose: enabling `claude` would duplicate MCP servers and skills).

Memory: Claude Code remains the source of truth for notes (`~/.claude/projects/<project>/memory/`). `project-context.ts` injects only the index of the nearest project (no subagents) and tells omp to write new notes in the same Claude format, so both tools share them. `~/Projects/claude-memories` (private, local only) backs up both: `sync.sh` copies the Claude notes to `projects/` and `~/.omp/agent/memories/` to `omp/`.

Not mirrored: Claude hooks without an omp event or tied to Claude internals (`context-mode-cache-heal`, `statusline`, `pixel-agents`/iTerm status), `MAX_MCP_OUTPUT_TOKENS` (omp spills long outputs to artifacts), output styles and the OS sandbox.

Extensions and `config.yml` are read when omp starts: reopen it after changing them.

### RTK

`extensions/rtk.ts` rewrites shell commands through `rtk`. Hermes gets the same hook from `rtk init -g --agent hermes`, which `setup.sh` runs when both are installed. Guards that match on command text must accept the `rtk ` prefix (`rtk grep`, `rtk find`, `rtk read`).

### Restore

`bash setup.sh` runs the omp section: backs up `config.yml`, copies `config.yml` and `mcp.json`, links `AGENTS.md`, `WATCHDOG.md`, `instructions/`, `commands/`, `rules/` and the three extensions (moving any existing file to `*.pre-dev-setup`), and installs the plugins in `plugins.txt`. Afterwards run `omp login`, open `omp` and run `/token-optimizer enable`, export `CONTEXT7_API_KEY`, and restore `claude-memories` with its `restore.sh`.

---

## Appendix: Quick Replication Checklist

```
[ ] Install Homebrew
[ ] Run: brew bundle install --file=~/Brewfile
[ ] git lfs install  (after brew install)
[ ] Create ~/.gitignore_global and register: git config --global core.excludesfile ~/.gitignore_global
[ ] Install Oh My Zsh
[ ] Clone zsh-autosuggestions and zsh-syntax-highlighting into OMZ custom plugins
[ ] Copy ~/.zshrc (update username in paths)
[ ] Copy ~/.p10k.zsh  OR  run `p10k configure`
[ ] Copy ~/.gitconfig (update name/email, keep delta + lfs config)
[ ] Install iTerm2, set font to MesloLGS NF 15pt
[ ] Install mise (curl https://mise.run | sh) and set up Node 24.13.1
[ ] Install pnpm (npm install -g pnpm) and bun (curl -fsSL https://bun.sh/install | bash)
[ ] Install Java JDKs via mise: mise install java@corretto-21 && mise install java@corretto-24
[ ] brew install --cask docker-desktop intellij-idea rider webstorm
[ ] Install VS Code, add 'code' to PATH (Cmd+Shift+P → Shell Command), install extensions or enable Settings Sync
[ ] Install asimov LaunchAgent: cp launchagents/homebrew.asimov.plist ~/Library/LaunchAgents/ && launchctl load ~/Library/LaunchAgents/homebrew.asimov.plist
[ ] Install Neovim + LazyVim
[ ] Copy nano config: cp nano/nanorc ~/.nanorc && mkdir -p ~/.nano && cp nano/typescript.nanorc ~/.nano/typescript.nanorc
[ ] Copy vim config: cp vim/vimrc ~/.vimrc
[ ] Set atuin config: enter_accept = true, workspaces = true
[ ] Log in: gh auth login, atuin login
[ ] Run: navi repo add denisidoro/cheats
[ ] Install Spotify + run: spicetify backup apply + install Marketplace
[ ] Install Claude Code (brew cask or npm)
[ ] Run setup.sh — links ~/.claude config (CLAUDE.md, RTK.md, statusline, rules, hooks, commands) to claude/ in this repo and copies settings.json
[ ] Verify hooks: bash ~/.claude/hooks/test-hooks.sh
[ ] Install Claude Code plugins: caveman + ponytail + context-mode + token-optimizer + coderabbit (setup.sh does it if claude is installed)
[ ] Project repos: setup.sh creates ~/Projects/{Github,Personal} and clones every repo listed in its "Project repos" section (add new repos there)
[ ] Clone personal skills: git clone https://github.com/atilio-ts/claude-skills ~/Projects/Personal/claude-skills + create symlinks (see section 15)
[ ] Install and configure file-stash MCP server (see section 15)
[ ] Seed user profile memory files under ~/.claude/projects/.../memory/
[ ] Apply macOS system preferences (see section 14 — Appearance, Trackpad, Keyboard, Finder, Dock, Mission Control, Accessibility, Energy)
[ ] brew install --cask rectangle maccy appcleaner itsycal stats vlc
[ ] Apply Rectangle defaults (see section 14)
[ ] Configure Maccy in Settings (see section 14)
[ ] AppCleaner: Preferences → SmartDelete → enable
[ ] brew install --cask postman redis-insight obsidian keystore-explorer github sublime-text pinta dbeaver-community
[ ] brew install --cask iterm2 itermai mattermost logitech-g-hub logi-options+
[ ] brew install --cask openvpn-connect realvnc-connect-viewer windows-app zoom microsoft-teams instantview firefox@developer-edition
[ ] Import .ovpn profile into OpenVPN Connect after install
[ ] Firefox Developer Edition: open it once, close it, then bash setup.sh (or cp firefox/user.js into the profile); install uBlock Origin + import the yokoffing Privacy Essentials list; set a Primary Password (see section 9b)
[ ] Sign in to: GitHub Desktop, Postman, Zoom, Logi Options+, Logitech G HUB
[ ] Open G HUB once with the C920 plugged in, then bash logitech-ghub/apply-c920-settings.sh (see section 14 — Input Devices)
[ ] Clone claude-code-stats: git clone https://github.com/AeternaLabsHQ/claude-code-stats ~/Projects/Github/claude-code-stats
[ ] Configure claude-code-stats: cp config.example.json config.json → edit plan_history
[ ] Set up cron job: */10 * * * * cd ~/Projects/Github/claude-code-stats && /opt/homebrew/bin/python3 extract_stats.py 2>&1 >> update.log
[ ] Create ~/.config/git/ignore with **/.claude/settings.local.json (only read if core.excludesfile is unset — see section 5)
[ ] Copy tmux config: cp tmux/tmux.conf ~/.tmux.conf
[ ] Copy iTerm2 dynamic profile: cp iterm2/dynamic-profile.json ~/Library/Application\ Support/iTerm2/DynamicProfiles/dev-setup.json → set as Default in iTerm2 Preferences
[ ] Apply Terminal.app theme: bash terminal/apply-terminal-theme.sh
[ ] Install opencode: brew install opencode (already in the Brewfile) → cp -r opencode/* ~/.config/opencode/ (setup.sh also symlinks the personal skills) → bun install → export CONTEXT7_API_KEY
[ ] Install omp: brew install can1357/tap/omp → bash setup.sh (links the config, installs the plugins) → omp login (anthropic, opencode-go, deepseek) → /token-optimizer enable → export CONTEXT7_API_KEY
[ ] Set up aws-vault profiles: aws-vault add <profile>
```
