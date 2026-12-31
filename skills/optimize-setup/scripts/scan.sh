#!/bin/bash
# Read-only health scan of the machine: versions, breakage, leftovers and usage.
# Usage: scan.sh [section]...   (no section runs them all)
# Sections: machine apps brew runtimes projects usage leftovers editors
# Lines starting with "!!" are problems worth reporting. Needs network for the .NET check.
set -u
export HOMEBREW_NO_AUTO_UPDATE=1
SECTIONS="machine apps brew runtimes projects usage leftovers editors"
PROJECTS=${PROJECTS_DIR:-$HOME/Projects}
SUPPORT="$HOME/Library/Application Support"

CELLAR=/opt/homebrew/Cellar

has() { command -v "$1" >/dev/null 2>&1; }
# limit SECONDS CMD...: kills a command that hangs and reports it, even inside a pipe
exec 3>&1
limit() {
  local secs=$1 rc; shift
  perl -e 'alarm shift; exec @ARGV or exit 127' "$secs" "$@" </dev/null; rc=$?
  [ $rc -eq 142 ] && echo "!! timed out after ${secs}s: $*" >&3
  return $rc
}
plist() { defaults read "$1/Contents/Info" "$2" 2>/dev/null; }

machine() {
  sysctl -n hw.memsize | awk '{print $1/1073741824 " GB RAM"}'
  sysctl vm.swapusage; uptime; df -h /System/Volumes/Data | tail -1
  limit 60 softwareupdate -l 2>&1 | grep -E '^\s*\*|No new software'
  local items
  if items=$(limit 20 osascript -e 'tell application "System Events" to get the name of every login item' 2>/dev/null); then
    echo "login items: ${items:-none}"
  else echo "!! login items not readable (Automation permission?)"; fi
  echo "-- RAM per app"
  ps -axm -o rss=,comm= | awk '{s=$1/1024; $1=""; n=$0; sub(/^ /,"",n)
    if (match(n,/[^\/]+\.app/)) n=substr(n,RSTART,RLENGTH); else sub(/.*\//,"",n); a[n]+=s}
    END{for(k in a) if(a[k]>120) printf "%6.0f MB %s\n", a[k], k}' | sort -rn | head -15
  echo "-- CPU"
  top -l 2 -s 3 -o cpu -n 10 -stats command,cpu,mem | awk '/^COMMAND/{n++} n==2'
  echo "-- detached headless browsers (left behind or a service: check the command)"
  ps -axo pid=,ppid=,etime=,command= |
    awk '$2==1 && /--headless/ && !/--type=/ {print substr($0,1,220)}'
}

apps() {
  local p v exe arch
  for p in /Applications/*.app "$HOME"/Applications/*.app; do
    [ -d "$p" ] || continue
    if [ -z "$(ls -A "$p")" ]; then echo "!! empty app, reinstall it: $p"; continue; fi
    v=$(plist "$p" CFBundleShortVersionString)
    exe="$p/Contents/MacOS/$(plist "$p" CFBundleExecutable)"
    arch=$(lipo -archs "$exe" 2>/dev/null)
    [ "$arch" = x86_64 ] && echo "!! Intel only (Rosetta): $p"
    echo "$(basename "$p") | ${v:-?} | last used $(mdls -raw -name kMDItemLastUsedDate "$p" 2>/dev/null | cut -c1-10) | $(du -sh "$p" 2>/dev/null | cut -f1)"
  done
}

brew_section() {
  echo "-- outdated"; limit 90 brew outdated --greedy --verbose
  echo "-- interrupted upgrades"
  find "$(brew --caskroom)" -maxdepth 2 -name '*.upgrading' | sed 's/^/!! /'
  echo "-- installed but not linked"
  local f
  for f in $(brew leaves); do
    ls "$CELLAR/${f##*/}"/*/bin >/dev/null 2>&1 || continue
    [ -e "/opt/homebrew/var/homebrew/linked/${f##*/}" ] || echo "$f (normal for keg-only formulae such as openjdk@21 and libpq)"
  done
  echo "-- missing dependencies"; limit 60 brew missing
  echo "-- doctor"; limit 90 brew doctor 2>&1 | grep -A4 '^Warning'
  echo "cache: $(du -sh "$(brew --cache)" 2>/dev/null | cut -f1)"
}

runtimes() {
  echo "-- node"; which -a node | uniq; node -v
  if has fnm; then
    fnm ls
    # whichever of these two lines runs last in ~/.zshrc puts its Node first on the PATH
    [ "$(grep -E '^[^#]*(brew shellenv|fnm env)' "$HOME/.zshrc" | tail -1 | grep -c 'brew shellenv')" -eq 1 ] &&
      echo "!! ~/.zshrc loads Homebrew after fnm: the Homebrew node wins"
  fi
  has mise && { mise ls; limit 60 mise outdated; }
  echo "-- npm global"; npm ls -g --depth=0; limit 60 npm outdated -g
  has pipx && pipx list --short; has uv && uv tool list
  echo "-- java"; /usr/libexec/java_home -V 2>&1 | grep -E '^ '
  has jenv && echo "jenv global: $(cat "$HOME/.jenv/version" 2>/dev/null)"
  if has dotnet; then
    echo "-- dotnet installed"; dotnet --list-sdks; dotnet --list-runtimes | grep NETCore.App
    echo "-- dotnet latest"
    if ! has jq; then echo "!! jq missing: latest .NET not checked"; return; fi
    curl -fsS -m 20 https://builds.dotnet.microsoft.com/dotnet/release-metadata/releases-index.json |
      jq -r '."releases-index"[] | "\(."channel-version") sdk \(."latest-sdk") runtime \(."latest-runtime") \(."support-phase")"' | head -7
  fi
}

projects() (
  cd "$PROJECTS" 2>/dev/null || { echo "!! projects folder not found: $PROJECTS"; exit 1; }
  echo "-- files"
  find . -maxdepth 6 \( -name node_modules -o -name .git \) -prune -o -type f \( -name pom.xml -o -name 'build.gradle*' \
    -o -name package.json -o -name '*.csproj' -o -name pyproject.toml -o -name requirements.txt -o -name Cargo.toml \
    -o -name go.mod -o -name composer.json -o -name '*.tf' -o -name '*.sol' -o -name '*.ipynb' -o -name '*.proto' \
    -o -name Dockerfile -o -name Jenkinsfile -o -name .gitlab-ci.yml -o -name Procfile -o -name .envrc -o -name .nvmrc \
    -o -name AndroidManifest.xml \) -print |
    sed -E 's#.*/##; s#.*(\.(csproj|tf|sol|ipynb|proto))$#*\1#' | sort | uniq -c | sort -rn
  echo "-- java levels"
  grep -rhoE --include='build.gradle*' --include=pom.xml --exclude-dir=node_modules \
    'JavaLanguageVersion.of\([0-9]+\)|<java.version>[^<]+|sourceCompatibility *= *[^ ]+' . | sort | uniq -c | sort -rn
  echo "-- dotnet targets"
  grep -rhoE --include='*.csproj' '<TargetFrameworks?>[^<]+' . | sort | uniq -c
  echo "-- gradle wrappers"
  find . -name node_modules -prune -o -name gradle-wrapper.properties -exec grep -hoE 'gradle-[0-9.]+-' {} + | sort | uniq -c
)

# Counts each Homebrew command in the shell history, following aliases from ~/.zshrc.
usage() {
  has atuin || { echo "atuin not installed, no usage data"; return; }
  local hist f bins b n total
  hist=$(mktemp)
  atuin history list --format '{command}' 2>/dev/null |
    awk 'NR==FNR { if (match($0,/^ *alias [^=]+=/)) { a=$2; sub(/=.*/,"",a); c=$0; sub(/^[^=]*=["\047]?/,"",c)
           split(c,w,/[ "\047]/); alias[a]=w[1] } next }
         { print ($1 in alias) ? alias[$1] : $1 }' "$HOME/.zshrc" - | sort | uniq -c > "$hist"
  echo "uses | formula   (0 = no direct use: check shell hooks, scripts and editors before removing)"
  for f in $(brew leaves --installed-on-request); do
    bins=$(ls "$CELLAR/${f##*/}"/*/bin 2>/dev/null | grep -v -e '^/' -e '^$' | sort -u); total=0
    [ -z "$bins" ] && continue
    for b in $bins; do n=$(awk -v b="$b" '$2==b{print $1}' "$hist"); total=$((total + ${n:-0})); done
    echo "$total | $f"
  done | sort -n
  rm -f "$hist"
}

leftovers() {
  echo "-- largest app data (check that each app still exists)"
  du -sh "$SUPPORT"/* 2>/dev/null | sort -rh | head -20
  echo "-- largest hidden folders and caches"
  du -sh "$HOME"/.[!.]* "$HOME"/Library/Caches/* 2>/dev/null | sort -rh | head -20
  echo "-- JetBrains data by version (only those older than the installed IDE can go)"; ls -d "$SUPPORT"/JetBrains/*20[0-9][0-9].* 2>/dev/null
  echo "-- broken links"
  find /opt/homebrew/bin /usr/local/bin "$HOME/.local/bin" "$HOME/.claude" -maxdepth 2 -type l ! -exec test -e {} \; -print 2>/dev/null | sed 's/^/!! /'
  echo "-- launch agents and daemons"
  local f prog
  for f in "$HOME"/Library/LaunchAgents/*.plist /Library/LaunchAgents/*.plist /Library/LaunchDaemons/*.plist; do
    [ -r "$f" ] || continue
    prog=$(plutil -extract Program raw -o - "$f" 2>/dev/null) || prog=$(plutil -extract ProgramArguments.0 raw -o - "$f" 2>/dev/null) || prog='?'
    case "$prog" in /*) [ -e "$prog" ] || printf '!! missing program: ' ;; esac
    echo "$(basename "$f" .plist) -> $prog"
  done
}

editors() {
  if has code; then code --version | head -1; echo "$(code --list-extensions | wc -l | tr -d ' ') extensions"
  else echo "!! code is not on the PATH"; fi
  if has spicetify; then
    local applied current
    applied=$(sed -n 's/^version *= *//p' "$HOME/.config/spicetify/config-xpui.ini" | head -1)
    current=$(plist /Applications/Spotify.app CFBundleShortVersionString)
    case "$applied" in "$current"*) echo "spicetify matches Spotify $current" ;;
      *) echo "!! spicetify was applied to $applied, Spotify is $current" ;; esac
  fi
  if limit 20 docker info >/dev/null 2>&1; then docker system df; docker ps -a --format '{{.Names}} | {{.Image}} | {{.Status}}'
  else echo "docker is not running: not checked"; fi
  if has claude; then
    claude --version; limit 30 claude plugin list
    # name and status only: the full line can carry keys in the arguments
    limit 90 claude mcp list 2>/dev/null | sed -nE 's/^(.+): .* - ([^-]*)$/\1 | \2/p' | sed -E 's/: .*\|/ |/'
  fi
  zsh -n "$HOME/.zshrc" && echo "zshrc syntax ok"
}

for s in "$@"; do
  case " $SECTIONS " in *" $s "*) ;; *) echo "unknown section: $s (use: $SECTIONS)" >&2; exit 2 ;; esac
done
[ $# -eq 0 ] && set -- $SECTIONS
for s in "$@"; do
  echo "## $s"
  case "$s" in brew) brew_section ;; *) "$s" ;; esac
done
exit 0
