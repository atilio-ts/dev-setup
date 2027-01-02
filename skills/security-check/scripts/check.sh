#!/bin/bash
# Read-only security check of this Mac. Lines starting with "!!" need attention.
# Usage: check.sh            compare against the accepted baseline
#        check.sh --accept   save the last inventory as the new baseline
set -u
export LC_ALL=C

STATE_DIR="${SECURITY_CHECK_STATE:-$HOME/.local/state/security-check}"
BASELINE="$STATE_DIR/baseline.txt"
LATEST="$STATE_DIR/latest.txt"
# Inventory entries the last run could not read, as line prefixes
UNREADABLE="$STATE_DIR/unreadable.txt"
# Process names of the installed antivirus, one per line
ANTIVIRUS="$STATE_DIR/antivirus.txt"
NOTARIZATION_URL=https://api.apple-cloudkit.com
FIREWALL=/usr/libexec/ApplicationFirewall/socketfilterfw
XPROTECT_MAX_DAYS=45
BACKUP_MAX_DAYS=14
FIRST_EPHEMERAL_PORT=49152

section() { printf '\n== %s\n' "$1"; }
ok()      { printf 'ok %s\n' "$1"; }
bad()     { printf '!! %s\n' "$1"; }
unknown() { printf '?? %s\n' "$1"; }

# expect <label> <pattern> <output>
expect() {
  if printf '%s' "$3" | grep -qiE "$2"; then ok "$1"
  else bad "$1: $(printf '%s' "${3:-no answer}" | head -1)"; fi
}

days_since() {
  local then
  then=$(date -j -f '%Y-%m-%d' "$1" +%s 2>/dev/null) || return 1
  echo $(( ($(date +%s) - then) / 86400 ))
}

check_age() {
  local days
  if ! days=$(days_since "$2"); then unknown "$1: date not available"
  elif [ "$days" -gt "$3" ]; then bad "$1: $days days old"
  else ok "$1: $days days old"; fi
}

check_protections() {
  section "protections"
  echo "macOS $(sw_vers -productVersion)"
  expect "system integrity protection" 'status: enabled' "$(csrutil status 2>&1)"
  expect "Gatekeeper" 'assessments enabled' "$(spctl --status 2>&1)"
  expect "disk encryption" 'FileVault is On' "$(fdesetup status 2>&1)"
  expect "firewall" 'State = [12]' "$($FIREWALL --getglobalstate 2>&1)"
  expect "firewall stealth mode" 'mode is on' "$($FIREWALL --getstealthmode 2>&1)"
  expect "password right after screen lock" 'delay is immediate' "$(sysadminctl -screenLock status 2>&1)"
  if pmset -g custom | awk '$1=="displaysleep" && $2==0 {f=1} END {exit !f}'; then
    bad "display never turns off"
  else ok "display turns off when idle"; fi

  local prefs=/Library/Preferences/com.apple.SoftwareUpdate key
  for key in AutomaticDownload AutomaticallyInstallMacOSUpdates ConfigDataInstall CriticalUpdateInstall; do
    case "$(defaults read $prefs $key 2>/dev/null)" in
      1) ok "update setting $key" ;;
      0) bad "update setting $key is off" ;;
      *) unknown "update setting $key not set" ;;
    esac
  done
  check_age "malware definitions" \
    "$(xprotect version 2>/dev/null | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)" $XPROTECT_MAX_DAYS

  local login=/Library/Preferences/com.apple.loginwindow
  [ "$(defaults read $login GuestEnabled 2>/dev/null)" = 1 ] && bad "guest account enabled" || ok "guest account off"
  defaults read $login autoLoginUser >/dev/null 2>&1 && bad "automatic login enabled" || ok "automatic login off"
}

check_antivirus() {
  section "antivirus"
  if [ ! -s "$ANTIVIRUS" ]; then unknown "no process names listed in $ANTIVIRUS"; return; fi
  local name
  while read -r name; do
    [ -n "$name" ] || continue
    if pgrep -x "$name" >/dev/null; then ok "$name running"; else bad "$name not running"; fi
  done < "$ANTIVIRUS"
}

check_network() {
  section "network"
  local service
  for service in com.openssh.sshd com.apple.screensharing com.apple.smbd; do
    if launchctl print "system/$service" >/dev/null 2>&1; then bad "$service is on"; else ok "$service off"; fi
  done
  networksetup -listallnetworkservices | tail -n +2 | sed 's/^\*//' | while read -r service; do
    local kind out
    for kind in autoproxyurl webproxy securewebproxy socksfirewallproxy; do
      out=$(networksetup "-get$kind" "$service" 2>/dev/null)
      printf '%s' "$out" | grep -q '^Enabled: Yes' &&
        bad "$kind on for $service: $(printf '%s' "$out" | grep -E '^(URL|Server)' | head -1)"
    done
  done
}

check_credentials() {
  section "credential permissions"
  local path
  for path in .ssh .aws .gnupg .npmrc .netrc .git-credentials .claude.json .docker/config.json .kube/config .config/gh/hosts.yml; do
    [ -e "$HOME/$path" ] || continue
    if [ -n "$(find -L "$HOME/$path" -maxdepth 0 -perm +077)" ]; then bad "~/$path open to other users"
    else ok "~/$path"; fi
  done
}

check_backup() {
  section "backup"
  if ! tmutil destinationinfo 2>/dev/null | grep -q '^Name'; then bad "no Time Machine disk configured"; return; fi
  check_age "last backup" \
    "$(tmutil latestbackup 2>/dev/null | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}' | tail -1)" $BACKUP_MAX_DAYS
}

check_startup_programs() {
  section "startup programs"
  local plist program found=0
  for plist in "$HOME"/Library/LaunchAgents/*.plist /Library/LaunchAgents/*.plist /Library/LaunchDaemons/*.plist; do
    [ -e "$plist" ] || continue
    program=$(startup_program "$plist")
    case "$program" in
      /tmp/*|/private/tmp/*|/var/tmp/*|/private/var/tmp/*|/Users/Shared/*) bad "$plist runs from a shared folder: $program"; found=1 ;;
      /*) [ -e "$program" ] || { bad "$plist points to a missing program: $program"; found=1; } ;;
    esac
  done
  [ $found -eq 0 ] && ok "no startup program missing or in a shared folder"
}

startup_program() {
  plutil -extract Program raw "$1" 2>/dev/null | grep '^/' ||
    plutil -extract ProgramArguments.0 raw "$1" 2>/dev/null
}

app_signature() {
  local out
  out=$(spctl -a -vv -t exec "$1" 2>&1)
  # The first online lookup can answer "unnotarized" for a notarized app
  if printf '%s' "$out" | grep -qE 'source=(Unnotarized )?Developer ID'; then
    sleep 3
    out=$(spctl -a -vv -t exec "$1" 2>&1)
    if printf '%s' "$out" | grep -qE 'source=(Unnotarized )?Developer ID' &&
      ! curl -s -m 5 -o /dev/null "$NOTARIZATION_URL"; then
      echo "app without Apple verification: $1" >> "$UNREADABLE"
      return
    fi
  fi
  printf '%s' "$out" | grep -qE 'source=(Notarized Developer ID|Apple System|Mac App Store)' && return
  echo "app without Apple verification: $1 ($(printf '%s' "$out" | grep -oE 'source=.*|origin=.*|a sealed.*|invalid.*' | head -1))"
}

# read_source <inventory label> <command...>: prints the output, records a failure
read_source() {
  local label=$1 out err_file="$STATE_DIR/stderr.tmp" status
  shift
  out=$("$@" 2>"$err_file")
  status=$?
  if [ $status -ne 0 ] && [ -z "$out" ] && [ -s "$err_file" ] && ! grep -q 'no crontab for' "$err_file"; then
    echo "$label: " >> "$UNREADABLE"
  fi
  rm -f "$err_file"
  printf '%s\n' "$out"
}

inventory() {
  local f
  for f in "$HOME"/Library/LaunchAgents/*.plist /Library/LaunchAgents/*.plist /Library/LaunchDaemons/*.plist; do
    [ -e "$f" ] && echo "startup: $f -> $(startup_program "$f")"
  done
  for f in /Library/PrivilegedHelperTools/*; do [ -e "$f" ] && echo "root helper: $f"; done
  read_source cron crontab -l | grep -vE '^(#|$)' | sed 's/^/cron: /'
  read_source "login item" osascript -e 'tell application "System Events" to get the name of every login item' |
    tr ',' '\n' | sed -e 's/^ *//' -e '/^$/d' -e 's/^/login item: /'
  read_source "system extension" systemextensionsctl list | grep -F '[activated enabled]' | awk -F'\t' '{sub(/ \(.*/, "", $4); print "system extension: " $4}'
  read_source "configuration profile" profiles list | sed -n 's/.*profileIdentifier: /configuration profile: /p'
  read_source "admin user" dscl . read /Groups/admin GroupMembership | tr ' ' '\n' | tail -n +2 | sed 's/^/admin user: /'
  grep -vE '^[[:space:]]*(#|$)' /etc/hosts | tr -s '[:blank:]' ' ' | sed 's/^/hosts: /'
  read_source "open to the network" lsof -nP -iTCP -sTCP:LISTEN | awk -v max=$FIRST_EPHEMERAL_PORT 'NR>1 && $9 !~ /^(127\.|\[::1\])/ {
    n=split($9, a, ":"); print "open to the network: " $1 (a[n] < max ? " port " a[n] : "")}'
  command -v brew >/dev/null && read_source "brew tap" brew tap | sed '/^$/d' | sed 's/^/brew tap: /'
  for f in "$HOME"/.vscode/extensions/*/; do
    [ -d "$f" ] && basename "$f" | sed -E -e 's/-[0-9]+\.[0-9].*$//' -e 's/^/vscode extension: /'
  done
  for f in /Applications/*.app /Applications/*/*.app "$HOME"/Applications/*.app; do [ -e "$f" ] && app_signature "$f"; done
}

# Drops the lines that belong to a source the last run could not read
readable_only() {
  awk -v list="$UNREADABLE" 'BEGIN { while ((getline p < list) > 0) prefix[p] }
    { for (p in prefix) if (index($0, p) == 1) next; print }'
}

compare_inventory() {
  section "changes since the accepted baseline"
  mkdir -p "$STATE_DIR" && chmod 700 "$STATE_DIR" || { bad "cannot write $STATE_DIR"; exit 1; }
  : > "$UNREADABLE"
  inventory | sort -u > "$LATEST"
  sed -e 's/: $//' -e 's/^/?? could not read: /' "$UNREADABLE"
  if [ ! -f "$BASELINE" ]; then
    echo "no baseline yet: full inventory"
    cat "$LATEST"
    return
  fi
  echo "baseline from $(stat -f '%Sm' -t '%Y-%m-%d' "$BASELINE")"
  comm -13 "$BASELINE" "$LATEST" | readable_only | sed 's/^/!! new: /'
  comm -23 "$BASELINE" "$LATEST" | readable_only | sed 's/^/gone: /'
}

case "${1:-}" in
  --accept)
    [ -s "$LATEST" ] || { echo "Run the check before accepting it" >&2; exit 1; }
    [ ! -s "$UNREADABLE" ] || { echo "Not saved: the last run could not read everything" >&2; exit 1; }
    cp "$LATEST" "$BASELINE" && echo "baseline saved: $(wc -l < "$BASELINE" | tr -d ' ') entries"
    exit ;;
  '') ;;
  *) echo "Usage: $0 [--accept]" >&2; exit 2 ;;
esac

check_protections
check_antivirus
check_network
check_credentials
check_backup
check_startup_programs
compare_inventory
