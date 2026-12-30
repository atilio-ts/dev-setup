#!/usr/bin/env bash
# setup.sh — restore dev environment on a new macOS machine
# Run from the root of this repo: bash setup.sh

set -e

REPO="$(cd "$(dirname "$0")" && pwd)"
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

ok()   { echo -e "${GREEN}✓${NC} $1"; }
warn() { echo -e "${YELLOW}!${NC} $1"; }
step() { echo -e "\n${YELLOW}▶${NC} $1"; }

# ─── Homebrew ────────────────────────────────────────────────────────────────
step "Homebrew"
if ! command -v brew &>/dev/null; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
  ok "Homebrew installed"
else
  ok "Homebrew already installed"
fi

brew bundle install --file="$REPO/git/Brewfile"
cp "$REPO/git/Brewfile" "$HOME/Brewfile"
ok "Brew packages installed and Brewfile copied to ~/"

git lfs install
ok "git-lfs initialized"

# ─── Shell ───────────────────────────────────────────────────────────────────
step "Shell — Zsh + Oh My Zsh + Powerlevel10k"
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  RUNZSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  ok "Oh My Zsh installed"
else
  ok "Oh My Zsh already installed"
fi

OMZ_CUSTOM="$HOME/.oh-my-zsh/custom/plugins"
[ ! -d "$OMZ_CUSTOM/zsh-autosuggestions" ] && \
  git clone https://github.com/zsh-users/zsh-autosuggestions "$OMZ_CUSTOM/zsh-autosuggestions"
[ ! -d "$OMZ_CUSTOM/zsh-syntax-highlighting" ] && \
  git clone https://github.com/zsh-users/zsh-syntax-highlighting "$OMZ_CUSTOM/zsh-syntax-highlighting"
ok "Zsh plugins cloned"

cp "$REPO/shell/zshrc" "$HOME/.zshrc"
cp "$REPO/shell/p10k.zsh" "$HOME/.p10k.zsh"
ok "Shell configs copied — update username paths in ~/.zshrc if needed"

# ─── Git ─────────────────────────────────────────────────────────────────────
step "Git"
cp "$REPO/git/gitconfig" "$HOME/.gitconfig"
cp "$REPO/git/gitconfig-personal" "$HOME/.gitconfig-personal"
[ -e "$HOME/.gitconfig-local" ] || cp "$REPO/git/gitconfig-work" "$HOME/.gitconfig-local"
cp "$REPO/git/gitignore_global" "$HOME/.gitignore_global"
git config --global core.excludesfile "$HOME/.gitignore_global"
ok "Git config copied and global gitignore registered"
warn "Update name/email in ~/.gitconfig if this is a different user"

# ─── Project repos ───────────────────────────────────────────────────────────
step "Project repos (~/Projects/{Github,Personal})"
clone_repo() {
  local dir="$HOME/Projects/$1" url="$2"
  if [ -d "$dir/.git" ]; then
    ok "$1 already cloned"
  elif git clone "$url" "$dir"; then
    ok "$1 cloned"
  else
    warn "$1 clone failed ($url) — check access and re-run"
  fi
}

mkdir -p "$HOME/Projects/Github" "$HOME/Projects/Personal"

clone_repo Github/agent-skills       https://github.com/vercel-labs/agent-skills
clone_repo Github/claude-code-stats  https://github.com/AeternaLabsHQ/claude-code-stats
clone_repo Github/ECC                https://github.com/affaan-m/ECC
clone_repo Github/gstack             https://github.com/garrytan/gstack
clone_repo Github/humanlayer-skills  https://github.com/humanlayer/skills
clone_repo Github/pixijs-skills      https://github.com/pixijs/pixijs-skills

clone_repo Personal/agent-file-stash          https://github.com/atilio-ts/agent-file-stash
clone_repo Personal/claude-skills             https://github.com/atilio-ts/claude-skills
clone_repo Personal/dev-setup                 https://github.com/atilio-ts/dev-setup
clone_repo Personal/fullstack-nest-js-starter https://github.com/atilio-ts/fullstack-nestjs-starter

# ─── Neovim (LazyVim) ────────────────────────────────────────────────────────
step "Neovim"
if [ ! -d "$HOME/.config/nvim" ]; then
  git clone https://github.com/LazyVim/starter "$HOME/.config/nvim"
  rm -rf "$HOME/.config/nvim/.git"
  ok "LazyVim starter cloned"
fi
cp "$REPO/nvim/init.lua" "$HOME/.config/nvim/init.lua"
cp "$REPO/nvim/lazy-lock.json" "$HOME/.config/nvim/lazy-lock.json"
cp "$REPO/nvim/lua/config/"*.lua "$HOME/.config/nvim/lua/config/"
ok "Neovim config copied"

# ─── nano ────────────────────────────────────────────────────────────────────
step "nano"
cp "$REPO/nano/nanorc" "$HOME/.nanorc"
mkdir -p "$HOME/.nano"
cp "$REPO/nano/typescript.nanorc" "$HOME/.nano/typescript.nanorc"
ok "nano config and TypeScript syntax copied"

# ─── vim ─────────────────────────────────────────────────────────────────────
step "vim"
cp "$REPO/vim/vimrc" "$HOME/.vimrc"
ok "vim config copied"

# ─── Firefox ─────────────────────────────────────────────────────────────────
step "Firefox"
FF_PROFILE=$(ls -d "$HOME/Library/Application Support/Firefox/Profiles/"*.dev-edition-default 2>/dev/null | head -1)
if [ -n "$FF_PROFILE" ]; then
  cp "$REPO/firefox/user.js" "$FF_PROFILE/user.js"
  ok "Firefox user.js copied — restart Firefox"
  warn "Manual: install uBlock Origin and import https://raw.githubusercontent.com/yokoffing/filterlists/main/privacy_essentials.txt; set a Primary Password"
else
  warn "Firefox Developer Edition profile not found — open it once, then copy firefox/user.js into its profile folder"
fi

# ─── tmux ────────────────────────────────────────────────────────────────────
step "tmux"
cp "$REPO/tmux/tmux.conf" "$HOME/.tmux.conf"
ok "tmux config copied"

# ─── Gradle ──────────────────────────────────────────────────────────────────
step "Gradle"
mkdir -p "$HOME/.gradle"
cp "$REPO/gradle/gradle.properties" "$HOME/.gradle/gradle.properties"
ok "Gradle user properties copied"

# ─── Atuin ───────────────────────────────────────────────────────────────────
step "Atuin"
mkdir -p "$HOME/.config/atuin"
cp "$REPO/atuin/config.toml" "$HOME/.config/atuin/config.toml"
ok "Atuin config copied — run 'atuin login' to sync history"

# ─── gh CLI ──────────────────────────────────────────────────────────────────
step "gh CLI"
mkdir -p "$HOME/.config/gh"
cp "$REPO/gh/config.yml" "$HOME/.config/gh/config.yml"
ok "gh config copied — run 'gh auth login' to authenticate"

# ─── VS Code ─────────────────────────────────────────────────────────────────
step "VS Code"
VSCODE_DIR="$HOME/Library/Application Support/Code/User"
if [ -d "$VSCODE_DIR" ]; then
  sed "s|\$HOME/|$HOME/|g" "$REPO/vscode/settings.json" > "$VSCODE_DIR/settings.json"
  ok "VS Code settings copied"
  warn "Install extensions: run 'code --install-extension <id>' or enable Settings Sync"
else
  warn "VS Code not found — install it first, then re-run this section"
fi

# ─── Terminal emulators ──────────────────────────────────────────────────────
step "iTerm2 dynamic profile"
mkdir -p "$HOME/Library/Application Support/iTerm2/DynamicProfiles"
cp "$REPO/iterm2/dynamic-profile.json" "$HOME/Library/Application Support/iTerm2/DynamicProfiles/dev-setup.json"
ok "iTerm2 dynamic profile installed — set 'dev-setup' as Default in Preferences → Profiles"

step "Terminal.app theme"
if [ -d "/Applications/Utilities/Terminal.app" ] || [ -d "/System/Applications/Utilities/Terminal.app" ]; then
  bash "$REPO/terminal/apply-terminal-theme.sh"
  ok "Terminal.app 'Basic' profile themed and set as default"
else
  warn "Terminal.app not found at expected path — skipping"
fi

# ─── opencode ────────────────────────────────────────────────────────────────
step "opencode"
if command -v opencode &>/dev/null || brew list opencode &>/dev/null 2>&1; then
  mkdir -p "$HOME/.config/opencode"
  cp -r "$REPO/opencode/"* "$HOME/.config/opencode/"
  [ -d "$HOME/.config/opencode/postman-plugin" ] || git clone https://github.com/postmanlabs/postman-plugin.git "$HOME/.config/opencode/postman-plugin"
  if command -v bun &>/dev/null; then
    (cd "$HOME/.config/opencode" && bun install) && ok "opencode config copied and dependencies installed"
  else
    warn "bun not found — run 'bun install' in ~/.config/opencode manually"
  fi
else
  warn "opencode not installed (brew install opencode) — skipping config copy"
fi

# ─── omp ─────────────────────────────────────────────────────────────────────
step "omp"
if command -v omp &>/dev/null; then
  OMP="$HOME/.omp/agent"
  mkdir -p "$OMP/extensions"
  [ -f "$OMP/config.yml" ] && cp -p "$OMP/config.yml" "$OMP/config.yml.bak-$(date +%F)"
  cp "$REPO/omp/config.yml" "$REPO/omp/mcp.json" "$OMP/"
  link_omp() {
    if [ -e "$2" ] && [ ! -L "$2" ]; then
      mv "$2" "$2.pre-dev-setup"
      warn "Existing $2 moved to $2.pre-dev-setup"
    fi
    ln -sfn "$1" "$2"
  }
  for item in AGENTS.md WATCHDOG.md instructions commands rules; do link_omp "$REPO/omp/$item" "$OMP/$item"; done
  for ext in rtk safety-guards project-context; do link_omp "$REPO/omp/extensions/$ext.ts" "$OMP/extensions/$ext.ts"; done
  while read -r kind spec name; do
    case "$kind" in
      marketplace) omp plugin marketplace list 2>/dev/null | grep -qF "$spec" || omp plugin marketplace add "$spec" || warn "omp marketplace $spec failed" ;;
      plugin) omp plugin list 2>/dev/null | grep -qF "$name" || omp plugin install "$spec" || warn "omp plugin $spec failed" ;;
    esac
  done < <(grep -Ev '^(#|$)' "$REPO/omp/plugins.txt")
  omp plugin list 2>/dev/null | grep -q caveman || npx -y github:JuliusBrussee/caveman -- --only omp || warn "caveman plugin install failed"
  ok "omp config linked from $REPO/omp (AGENTS.md, instructions, commands, own extensions); config.yml and mcp.json copied; plugins installed"
  warn "Run 'omp login' (anthropic, opencode-go, deepseek), 'omp' then '/token-optimizer enable', and export CONTEXT7_API_KEY. agent-file-stash.ts is written by its own tool ('agent-file-stash init --hooks')"
else
  warn "omp not installed (brew install can1357/tap/omp) — skipping omp setup"
fi

# ─── RTK hooks for other agents ──────────────────────────────────────────────
step "RTK hooks (hermes)"
if command -v rtk &>/dev/null && command -v hermes &>/dev/null; then
  rtk init -g --agent hermes --auto-patch
  ok "RTK hook installed for hermes (opencode and omp get theirs from the tracked rtk.ts files)"
else
  warn "rtk or hermes not installed — skipping hermes hook"
fi

# ─── Claude Code ─────────────────────────────────────────────────────────────
step "Claude Code"
mkdir -p "$HOME/.claude"
for item in CLAUDE.md RTK.md statusline-command.sh rules hooks commands; do
  target="$HOME/.claude/$item"
  if [ -e "$target" ] && [ ! -L "$target" ]; then
    mv "$target" "$target.pre-dev-setup"
    warn "Existing ~/.claude/$item moved to $item.pre-dev-setup"
  fi
  ln -sfn "$REPO/claude/$item" "$target"
done
chmod +x "$REPO/claude/statusline-command.sh" "$REPO/claude/hooks/"*.sh
if [ -e "$HOME/.claude/settings.json" ] && [ ! -L "$HOME/.claude/settings.json" ]; then
  cp "$HOME/.claude/settings.json" "$HOME/.claude/settings.json.pre-dev-setup"
  warn "Existing ~/.claude/settings.json backed up as settings.json.pre-dev-setup"
fi
[ -L "$HOME/.claude/settings.json" ] && unlink "$HOME/.claude/settings.json"
cp "$REPO/claude/settings.json" "$HOME/.claude/settings.json"
ok "Claude Code config linked from $REPO/claude (CLAUDE.md, RTK.md, statusline, rules, hooks, commands); settings.json copied"

# ─── code-review-graph ───────────────────────────────────────────────────────
step "code-review-graph"
if ! command -v code-review-graph &>/dev/null; then
  pipx install code-review-graph
  ok "code-review-graph installed"
else
  ok "code-review-graph already installed"
fi
mkdir -p "$HOME/.claude/code-review-graph"
ln -sfn "$REPO/claude/code-review-graph/languages.toml" "$HOME/.claude/code-review-graph/languages.toml"
ok "Global languages.toml (markdown) linked into ~/.claude/code-review-graph/"
bash "$REPO/code-review-graph/apply-patches.sh"
ok "code-review-graph patches applied (.vscode visibility, global languages.toml fallback, .vscode-scoped config path)"
warn "Reapply patches after every 'pipx upgrade code-review-graph' — run: $REPO/code-review-graph/apply-patches.sh"
warn "Build new projects with: code-review-graph build --data-dir .vscode/code-review-graph"

# ─── Spicetify ───────────────────────────────────────────────────────────────
step "Spicetify"
if command -v spicetify &>/dev/null && [ -d "/Applications/Spotify.app" ]; then
  mkdir -p "$HOME/.config/spicetify"
  sed "s|\$HOME/|$HOME/|g" "$REPO/spicetify/config-xpui.ini" > "$HOME/.config/spicetify/config-xpui.ini"
  spicetify backup apply 2>/dev/null || true
  ok "Spicetify config applied — install Marketplace theme manually if needed"
else
  warn "Spotify or spicetify not found — skipping"
fi

# ─── asimov (Time Machine exclusions) ────────────────────────────────────────
step "asimov"
LAUNCHAGENTS_DIR="$HOME/Library/LaunchAgents"
mkdir -p "$LAUNCHAGENTS_DIR"
cp "$REPO/launchagents/homebrew.asimov.plist" "$LAUNCHAGENTS_DIR/homebrew.asimov.plist"
launchctl load "$LAUNCHAGENTS_DIR/homebrew.asimov.plist" 2>/dev/null || true
ok "asimov LaunchAgent installed and loaded"

# ─── brew upgrade daily ──────────────────────────────────────────────────────
step "brew upgrade LaunchAgent"
cp "$REPO/launchagents/com.atilio.brew-upgrade.plist" "$LAUNCHAGENTS_DIR/com.atilio.brew-upgrade.plist"
launchctl load "$LAUNCHAGENTS_DIR/com.atilio.brew-upgrade.plist" 2>/dev/null || true
ok "brew upgrade LaunchAgent installed and loaded"

# ─── navi cheatsheets ────────────────────────────────────────────────────────
step "navi"
navi repo add denisidoro/cheats 2>/dev/null || true
ok "navi community cheatsheets added"

# ─── macOS defaults ──────────────────────────────────────────────────────────
step "macOS Dock"
defaults write com.apple.dock orientation left
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock tilesize -int 66
killall Dock
ok "Dock configured (left, autohide, size 66)"

# ─── Claude Code plugins ──────────────────────────────────────────────────────
step "Claude Code plugins"
if command -v claude &>/dev/null; then
  for marketplace in JuliusBrussee/caveman DietrichGebert/ponytail mksglu/context-mode alexgreensh/token-optimizer; do
    claude plugin marketplace add "$marketplace" 2>/dev/null || true
  done
  for plugin in caveman@caveman ponytail@ponytail context-mode@context-mode \
    token-optimizer@alexgreensh-token-optimizer coderabbit@claude-plugins-official; do
    claude plugin install "$plugin" 2>/dev/null || true
  done
  ok "Plugins installed: caveman, ponytail, context-mode, token-optimizer, coderabbit"
else
  warn "Claude Code not found — install it first, then run plugins setup"
fi

# ─── Personal Claude skills ───────────────────────────────────────────────────
step "Personal Claude skills (atilio-ts/claude-skills)"
CLAUDE_SKILLS_DIR="$HOME/Projects/Personal/claude-skills"
if [ ! -d "$CLAUDE_SKILLS_DIR" ]; then
  mkdir -p "$HOME/Projects/Personal"
  git clone https://github.com/atilio-ts/claude-skills "$CLAUDE_SKILLS_DIR"
  ok "claude-skills repo cloned"
else
  ok "claude-skills repo already present"
fi

"$CLAUDE_SKILLS_DIR/install.sh"
ok "claude-skills skills and agents linked"
TEAM_SKILLS_DIR="$HOME/Projects/Institucional/claude-skills"
if [ ! -d "$TEAM_SKILLS_DIR" ] && [ -n "${TEAM_SKILLS_REPO:-}" ]; then
  mkdir -p "$(dirname "$TEAM_SKILLS_DIR")"
  GIT_TERMINAL_PROMPT=0 git clone "$TEAM_SKILLS_REPO" "$TEAM_SKILLS_DIR" || warn "Team skills clone failed — check access"
fi
if [ -d "$TEAM_SKILLS_DIR" ]; then
  "$CLAUDE_SKILLS_DIR/install.sh" --src "$TEAM_SKILLS_DIR" --only review,sec-audit,tdd,tester-pattern
else
  warn "Team skills missing: the reviewer and implementer agents need review, sec-audit and tdd. Re-run with TEAM_SKILLS_REPO=<git url>"
fi


bash "$REPO/claude/skill-patches/apply.sh"

# Link dev-setup project skills (repo-local only, never global)
mkdir -p "$REPO/.claude/skills" "$REPO/.omp/skills"
for skill_dir in "$REPO/skills/"*/; do
  skill_name="$(basename "$skill_dir")"
  if [ -f "$skill_dir/SKILL.md" ]; then
    ln -sfn "../../skills/${skill_name}" "$REPO/.claude/skills/${skill_name}"
    ln -sfn "../../skills/${skill_name}" "$REPO/.omp/skills/${skill_name}"
    ok "project skill '${skill_name}' linked into .claude/skills and .omp/skills"
  fi
done
for entry in .claude/ .omp/; do
  grep -qxF "$entry" "$REPO/.git/info/exclude" 2>/dev/null || echo "$entry" >> "$REPO/.git/info/exclude"
done

# ─── Third-party Claude skills ────────────────────────────────────────────────
step "Third-party Claude skills (humanlayer/skills)"
HUMANLAYER_DIR="$HOME/Projects/Github/humanlayer-skills"
if [ ! -d "$HUMANLAYER_DIR" ]; then
  mkdir -p "$HOME/Projects/Github"
  git clone https://github.com/humanlayer/skills "$HUMANLAYER_DIR"
fi
ln -sfn "$HUMANLAYER_DIR/plugins/show-me/skills/show-me" "$HOME/.claude/skills/show-me"
ok "humanlayer skill linked: show-me"

# ─── MCP servers (user scope, stored in ~/.claude.json) ───────────────────────
step "MCP servers"
if command -v claude &>/dev/null; then
  /opt/homebrew/bin/npm install -g agent-file-stash 2>/dev/null || true
  claude mcp remove filestash -s user >/dev/null 2>&1 || true
  claude mcp add --scope user filestash -e FILESTASH_DIR=.vscode/file-stash -- /opt/homebrew/bin/agent-file-stash serve
  ok "filestash MCP registered"

  claude mcp remove code-review-graph -s user >/dev/null 2>&1 || true
  claude mcp add --scope user code-review-graph -- "$HOME/.local/bin/code-review-graph" serve
  ok "code-review-graph MCP registered"

  claude mcp remove atlassian -s user >/dev/null 2>&1 || true
  claude mcp add --scope user --transport http atlassian https://mcp.atlassian.com/v2/mcp
  ok "atlassian MCP registered (authenticate with /mcp on first use)"

  if [ -n "${CONTEXT7_API_KEY:-}" ]; then
    claude mcp remove context7 -s user >/dev/null 2>&1 || true
    claude mcp add --scope user --transport http context7 https://mcp.context7.com/mcp --header "Authorization: Bearer $CONTEXT7_API_KEY"
    ok "context7 MCP registered"
  else
    warn "CONTEXT7_API_KEY not set — export it (key from context7.com/dashboard) and re-run to register context7"
  fi
else
  warn "Claude Code not found — install it first, then re-run to register MCP servers"
fi

# ─── Pixel Agents ────────────────────────────────────────────────────────────
step "Pixel Agents"
/opt/homebrew/bin/npm install -g pixel-agents 2>/dev/null && ok "pixel-agents installed" || warn "pixel-agents install failed"
mkdir -p "$HOME/.pixel-agents"
for f in config.json layout.json; do
  [ -f "$REPO/pixel-agents/$f" ] || continue
  if [ ! -f "$HOME/.pixel-agents/$f" ]; then
    sed "s|\$HOME/|$HOME/|g" "$REPO/pixel-agents/$f" > "$HOME/.pixel-agents/$f"
    ok "~/.pixel-agents/$f restored"
  else
    ok "~/.pixel-agents/$f already exists"
  fi
done

# ─── claude-code-stats ───────────────────────────────────────────────────────
step "claude-code-stats"
STATS_DIR="$HOME/Projects/Github/claude-code-stats"
if [ ! -d "$STATS_DIR" ]; then
  mkdir -p "$HOME/Projects/Github"
  git clone https://github.com/AeternaLabsHQ/claude-code-stats "$STATS_DIR"
  ok "claude-code-stats cloned"
else
  ok "claude-code-stats already cloned"
fi

if [ ! -f "$STATS_DIR/config.json" ]; then
  cp "$STATS_DIR/config.example.json" "$STATS_DIR/config.json"
  ok "config.json created from example — update display_name and plan_history"
else
  ok "config.json already exists"
fi

PYTHON3_BIN="$(command -v python3)"
CRON_JOB="*/10 * * * * cd $STATS_DIR && $PYTHON3_BIN extract_stats.py 2>&1 >> update.log"
if ! crontab -l 2>/dev/null | grep -qF "claude-code-stats"; then
  (crontab -l 2>/dev/null; echo "$CRON_JOB") | crontab -
  ok "cron job installed (every 10 min)"
else
  ok "cron job already installed"
fi

# ─── Postman CLI ─────────────────────────────────────────────────────────────
step "Postman CLI"
if ! command -v postman &>/dev/null; then
  curl -o- "https://dl-cli.pstmn.io/install/unix.sh" | sh
  ok "Postman CLI installed"
else
  ok "Postman CLI already installed"
fi

# ─── SonarQube CLI ───────────────────────────────────────────────────────────
step "SonarQube CLI"
if [ ! -x "$HOME/.local/share/sonarqube-cli/bin/sonar" ]; then
  curl -o- https://raw.githubusercontent.com/SonarSource/sonarqube-cli/refs/heads/master/user-scripts/install.sh | bash
  ok "SonarQube CLI installed"
else
  ok "SonarQube CLI already installed"
fi

# ─── Done ────────────────────────────────────────────────────────────────────
echo ""
echo -e "${GREEN}Setup complete.${NC} Remaining manual steps:"
echo "  • source ~/.zshrc  (or open a new terminal)"
echo "  • p10k configure   (if font isn't rendering correctly)"
echo "  • gh auth login"
echo "  • atuin login"
echo "  • Install mise: curl https://mise.run | sh  →  mise install node@24.13.1"
echo "  • Install Java JDKs (Corretto 21, 24): mise install java@corretto-21 java@corretto-24"
echo "  • VS Code: Cmd+Shift+P → 'Shell Command: Install code command in PATH'"
