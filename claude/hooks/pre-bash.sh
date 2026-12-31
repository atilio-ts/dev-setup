#!/usr/bin/env bash

input=$(cat)
cmd=$(echo "$input" | jq -r '.tool_input.command // empty')

source "$(dirname "$0")/strip-quoted.sh"
check=$(strip_quoted "$cmd" | sed -E 's/(&&|\|\||;)/\n/g')

# git with any global options before the subcommand (git -C dir push ...)
GIT='git( +(-[Cc]|--git-dir|--work-tree|--namespace|--exec-path|--config-env) +[^ ]+| +--?[a-zA-Z][^ ]*)* +'
RM='(^|[ /(`])rm'
RECURSIVE='(-[a-zA-Z]*[rR][a-zA-Z]*|--recursive)'
FORCE='(-[a-zA-Z]*f[a-zA-Z]*|--force)'
SUDO='sudo( +-[a-zA-Z]+( +[^ -][^ ]*)?)* +'
SYSTEM_DIR='/(etc|usr|bin|sbin)/'

# unstaging (restore --staged) and git rm are recoverable: rename them so no pattern below matches
check=$(sed -E -e '/restore( [^|]*)? (--staged|-[a-zA-Z]*S)/{/ (--worktree|-[a-zA-Z]*W)/!s/restore/unstage/;}' \
  -e "s/(${GIT})rm /\1untrack /" <<< "$check")

destructive_patterns=(
  # git — force / rewrite history
  "${GIT}reset( [^|]*)? --(hard|merge|keep)"
  "${GIT}push( [^|]*)? (--force|--mirror|-[a-zA-Z]*f[a-zA-Z]*( |$))"
  "${GIT}push( [^|]*)?[ :]\+[^ ]"
  "${GIT}rebase( [^|]*)? (-i|--interactive)( |$)"
  "${GIT}rebase( [^|]*)? --onto"
  "${GIT}filter-(branch|repo)"
  "${GIT}commit[^|]*--amend"
  "${GIT}reflog[^|]*(delete|expire)"

  # git — discard working tree / index / stash
  "${GIT}clean( [^|]*)? (-[a-zA-Z]*f|--force)"
  "${GIT}(checkout|restore)( [^|]*)? \.( |/|$)"
  "${GIT}checkout( [^|]*)? -- "
  "${GIT}stash +(drop|clear)"
  "${GIT}(checkout|switch)( [^|]*)? (-[a-zA-Z]*f[a-zA-Z]*|--force|--discard-changes)( |$)"
  "${GIT}worktree +remove( [^|]*)? (-f|--force)( |$)"
  "${GIT}gc( [^|]*)? --prune=(now|all)"

  # git — delete branches / tags / remotes
  "${GIT}branch( [^|]*)? (-[a-zA-Z]*[dDMf][a-zA-Z]*|--delete|--force)( |$)"
  "${GIT}update-ref( [^|]*)? (-d|--delete)( |$)"
  "${GIT}tag( [^|]*)? (-d|--delete)( |$)"
  "${GIT}push( [^|]*)? (--delete|--prune|-d)( |$)"
  "${GIT}push( [^|]*)? :[^ ]"
  "${GIT}push[^|]*:refs/tags/"
  "${GIT}remote( [^|]*)? (remove|rm)( |$)"

  # git — config tampering
  "${GIT}config[^|]*--(global|system)"

  # filesystem — recursive delete
  "${RM}( [^|]*)? ${RECURSIVE}( [^|]*)? ${FORCE}( |$)"
  "${RM}( [^|]*)? ${FORCE}( [^|]*)? ${RECURSIVE}( |$)"
  "${RM}( [^|]*)? -[a-zA-Z]*([rR][a-zA-Z]*f|f[a-zA-Z]*[rR])"
  "rmdir.*--ignore-fail"

  # filesystem — dangerous overwrites, permissions, secure delete, format
  "dd (if|of)="
  "> *${SYSTEM_DIR}"
  "tee( +-a)? +${SYSTEM_DIR}"
  "chmod( .*)? (0?777|a\+rwx)( |$)"
  "chown (-R )?root"
  "shred |wipe |mkfs[. ]|truncate( .*)? (-s|--size)"

  # privilege escalation
  "${SUDO}(chmod|chown|su|bash|zsh|sh|rm)( |$)"
  "sudo( .*)? -(i|s)( |$)"

  # database — destructive DDL / DML
  "DROP (TABLE|DATABASE|SCHEMA)"
  "TRUNCATE "
  "DELETE FROM.*WHERE.*(1=1|true)"
  "(psql|mysql).*(DROP|TRUNCATE)"
  "sqlite3.*(DROP|DELETE FROM)"

  # process — kill system processes
  "kill -(s +)?(9|(SIG)?KILL)|pkill|killall"

  # package publishing — accidental releases
  "(npm|pnpm|yarn|pip|cargo)( +npm)? +publish|twine upload|gem push"

  # arbitrary code from network
  "(curl|wget).*\| *(sudo +)?([^ |]*/)?(ba|z|da|k)?sh([^[:alnum:]]|$)"
  "(ba|z|da|k)?sh +<\((curl|wget)"
)

destructive=$(IFS='|'; echo "${destructive_patterns[*]}")
if grep -qE -e "$destructive" <<< "$check"; then
  echo "Destructive command blocked: $cmd" >&2
  exit 2
fi

# curl/wget piped into python or node runs downloaded code, unless the interpreter gets -c/-m/-e
interp='(curl|wget).*\| *((sudo|env) +)?([^ |;&]*/)?(python3?|node)'
while [[ "$check" == *curl* || "$check" == *wget* ]] && IFS= read -r line; do
  if echo "$line" | grep -qE "${interp}([^[:alnum:].]|$)" && ! echo "$line" | grep -qE "${interp} +-[cme]([^[:alnum:]]|$)"; then
    echo "Destructive command blocked: $cmd" >&2
    exit 2
  fi
done <<< "$check"

sensitive=$(printf '%s' "$cmd" | perl -0777 -ne '
  s/<<-?\s*(["\x27]?)(\w+)\1([^\n]*)\n.*?\n[ \t]*\2[ \t]*(?:\n|\z)/$3\n/gs;
  s/\bjq( -[a-zA-Z]+)* (["\x27])\s*\.mcpServers\s*\|\s*keys\s*\2 +(~|\$HOME)\/\.claude\.json(?=\s|$)//g;
  s/(["\x27])((?:(?!\1).)*)\1/$2 =~ m{[\\|()\[\]{}^+?]} ? q("") : $&/ge;
  for my $seg (split /&&|\|\||;|\||\n/) {
    $seg =~ s/^\s+//;
    my @w = split /\s+/, $seg;
    shift @w while @w && $w[0] =~ /^(sudo|rtk|proxy)$/;
    next unless @w && $w[0] =~ /^(cat|less|more|head|tail|bat|nl|tac|xxd|od|strings|base64|cp|mv|scp|rg|grep|jq|cut|sort|uniq|tr|paste|column|diff|python3?|node|perl|ruby|awk|sed|source|\.|read)$/;
    for my $a (@w[1..$#w]) {
      (my $p = $a) =~ s/^["\x27]|["\x27]$//g;
      $p =~ s/^~/$ENV{HOME}/;
      $p =~ s/:[^\/:]*$//;
      if ($p =~ m{(?<!process)(?<!meta)\.env(\.(?!(?:example|sample|template|dist|md)$)[^/]*)?$|\.pem$|\.key$|(^|/)\.ssh(/|$)|(^|/)\.aws(/|$)|(^|/)\.(netrc|git-credentials|claude\.json|credentials\.json)$|^\Q$ENV{HOME}\E/\.npmrc$|/\.config/gh/hosts\.yml$|/\.docker/config\.json$|/\.kube/config$}) { print "1"; exit }
    }
  }')
if [ -n "$sensitive" ]; then
  echo "Blocked: reading a sensitive file via bash: $cmd" >&2
  exit 2
fi

exit 0