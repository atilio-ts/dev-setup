---
name: optimize-setup
version: 1.0.0
description: |
  General scan and cleanup of the machine, app by app: editors, IDEs,
  databases, Docker, browsers, chat and media apps, SDKs and caches.
  Compares what is installed and configured against what the projects
  in ~/Projects actually use, lists what to remove, install or reconfigure,
  waits for approval, applies it reversibly and backs the result up into
  this repo. Use when the machine feels slow, swap is high, the disk is
  filling up, or after a few months without a cleanup.
allowed-tools:
  - Bash
  - Read
  - Edit
  - Write
---

# optimize-setup

Scan, clean and tune every app on the machine against the real usage in `~/Projects`, then back the result up into this repo. Run it from the root of `dev-setup`.

The target values (memory caps, plugins, extensions, prefs) live in `DEV_SETUP.md`, each in its app's section. This skill is the procedure; `DEV_SETUP.md` is the reference. When a decision changes a target, update `DEV_SETUP.md` too.

## Rules

- **Scan first, change nothing.** Every app gets a read-only pass. Present the full list, wait for approval, then apply.
- **Reversible by default.** Move files and folders to `~/.Trash/<topic>-<YYYYMMDD>/`, never `rm`. Copy every config file to the session scratchpad before editing it. The only deliberate exceptions are `brew cleanup --prune=all`, `docker builder prune -f` and `docker image prune -f`: caches that rebuild on demand.
- **App closed before its config is edited.** Apps rewrite their config on exit. Check with `ps aux | grep -c "[A]pp.app/Contents/MacOS"`. If it's running, ask the user to close it; never quit an app you didn't start.
- **`sudo` commands go to the user.** Hand over the exact command to run with `! <command>`, then verify the result.
- **Protected folders.** macOS blocks the terminal from some app data (Firefox profile, Teams containers): `Operation not permitted`. Don't ask for Full Disk Access by default, because it needs a terminal restart that ends the session. Prepare the file, open the folder with `open "<path>"` and `open -R <file>`, and let the user drag it in Finder.
- **Never prune Docker volumes or stopped containers:** local databases live there.
- **Check before trusting a default.** Confirm a setting's current value in the app's config before recommending a change (for example, Rider's solution-wide analysis is already off by default).
- Report in the user's language, in plain sentences; one approval question at the end.

## Step 1 — Machine overview

```bash
sysctl -n hw.memsize | awk '{print $1/1073741824" GB RAM"}'; sysctl vm.swapusage; uptime
df -h / | tail -1
ls /Applications
osascript -e 'tell application "System Events" to get the name of every login item'
ls ~/Library/LaunchAgents /Library/LaunchAgents
# RAM per app
ps -axm -o rss=,comm= | awk '{s=$1/1024; $1=""; n=$0; sub(/^ /,"",n); if (match(n,/[^\/]+\.app/)) n=substr(n,RSTART,RLENGTH); else sub(/.*\//,"",n); a[n]+=s} END{for(k in a) if(a[k]>120) printf "%6.0f MB %s\n", a[k], k}' | sort -rn | head -25
# CPU
top -l 2 -s 5 -o cpu -n 12 -stats command,cpu,mem | awk '/^COMMAND/{n++} n==2'
```

Flag Intel-only apps (they run under Rosetta):

```bash
for p in /Applications/*.app; do exe="$p/Contents/MacOS/$(defaults read "$p/Contents/Info" CFBundleExecutable 2>/dev/null)"; a=$(lipo -archs "$exe" 2>/dev/null); [ "$a" = "x86_64" ] && echo "Rosetta: $p"; done
```

## Step 2 — What the projects actually use

Every recommendation is grounded in this. Use `find -maxdepth 5 -not -path '*/node_modules/*'` under `~/Projects`:

- Build files and languages: `pom.xml`, `build.gradle`, `*.gradle.kts`, `package.json`, `*.csproj`, `pyproject.toml`, `Cargo.toml`, `composer.json`, `*.sol`, `CMakeLists.txt`, `*.ipynb`, `*.proto`, `Dockerfile`, `Jenkinsfile`, `.gitlab-ci.yml`.
- Java levels: `JavaLanguageVersion.of(N)`, `sourceCompatibility`, `<java.version>`.
- .NET targets: `<TargetFramework(s)>` per `.csproj` (no target = .NET Framework, which doesn't build on macOS).
- JS dependencies: grep `package.json` for `tailwindcss`, `jest`, `vitest`, `mocha`, `react-native`, `prisma`, `bootstrap`, `playwright`.
- Databases and messaging: grep build files for `postgresql`, `mysql`, `mssql-jdbc`, `dynamodb`, `redis`, `kafka`, `rabbit`.
- Gradle wrapper versions: `gradle-wrapper.properties`.

## Step 3 — Scan app by app

For each app: version, architecture, extensions or plugins, config file, cache size, and how it compares with Step 2 and with `DEV_SETUP.md`. Classify every finding as **remove**, **doubtful** (leave unless the user says so), **install** or **config issue**.

### VS Code

- `code --list-extensions --show-versions` against the stack. Remove extensions for languages that no project uses, duplicates (several git graphs, icon themes, JSON/XML formatters, path completion), extensions that duplicate built-in features (tag closing and renaming, bracket colors, image paste in Markdown) and risky ones (auto-commit on save, CORS disablers).
- **Uninstalling an extension pack also removes its members.** Save `code --list-extensions` before uninstalling, diff it afterwards and reinstall anything removed by accident.
- `settings.json`: keys for extensions that are no longer installed, a `editor.defaultFormatter` pointing to a missing extension, `security.workspace.trust.untrustedFiles` set to `open`, and `java.configuration.runtimes` matching the installed JDKs (`/usr/libexec/java_home -V`).
- Empty or unused profiles: `globalStorage/storage.json` → `userDataProfiles`. Delete them with VS Code closed: remove the entry, move `profiles/<id>` to the Trash and drop `lastKnownMenubarData`. Settings Sync should push the deletion; if the profile comes back, delete it once from the UI.

### JetBrains (IntelliJ, Rider, WebStorm)

- Config: `~/Library/Application Support/JetBrains/<IDE><version>/`; caches: `~/Library/Caches/JetBrains/`. Old versions take several GB each. Move every version except the current one to the Trash.
- Plugins: read `plugins/*/lib/*.jar` → `META-INF/plugin.xml` for `<id>` and `<name>`, plus `disabled_plugins.txt`. **Bundled plugins only turn off through `disabled_plugins.txt`;** deleting their folder just restores the built-in copy. To remove one, move its folder to the Trash and add its id to `disabled_plugins.txt`.
- Check that nothing needed is disabled (for example, `org.jetbrains.kotlin` when there are `.gradle.kts` files).
- Memory: `<IDE><version>/idea.vmoptions` (`-Xmx`). The IDEs must be closed.

### DBeaver

- Heap: `-Xmx` in `/Applications/DBeaver.app/Contents/Eclipse/dbeaver.ini`. Every update resets it.
- `~/Library/DBeaverData/workspace6/General/.dbeaver/data-sources.json`: on remote connections, `@dbeaver-show-non-default-db@` = `true` opens one connection per database. Never copy this file into the repo: it holds hosts and users.
- Logs: `workspace6/.metadata/dbeaver-debug*.log` (look for `OutOfMemory`, timeouts).

### Docker

- `docker system df`; settings: `~/Library/Group Containers/group.com.docker/settings-store.json` (`MemoryMiB`, `Cpus`, `UseResourceSaver`). Compare `docker stats --no-stream` with the reserved memory. Edit settings with Docker closed.
- Safe cleanup: `docker builder prune -f` and `docker image prune -f`.
- Login item: `osascript -e 'tell application "System Events" to delete login item "Docker"'`.

### Firefox

- The profile can't be read from the terminal. Get the version from `Info.plist`, measure memory by process type (`ps` for `firefox` and `-isForBrowser`), and the cache under `~/Library/Caches/Firefox`.
- `firefox/user.js` is Betterfox plus the personal overrides. Keep both blocks when updating: replacing the whole file has dropped the overrides before.
- Extensions: ask the user to paste the table from `about:support` → Add-ons. Remove blockers that overlap uBlock Origin, extensions for features Firefox or macOS already has, and the ones with access to every site that aren't needed.

### Spotify and Spicetify

- `spicetify -v`, `brew outdated spicetify-cli`, and the `[Backup]` version in `~/.config/spicetify/config-xpui.ini` against Spotify's `CFBundleShortVersionString`. If they differ, run `spicetify clear && spicetify backup apply` with Spotify closed.
- Keep the config minimal: no theme, no injected CSS or JS, only the custom apps the user wants.
- Cache: `~/Library/Caches/com.spotify.client`; cap it with `storage.size=1024` in `~/Library/Application Support/Spotify/prefs`.

### Mattermost, Teams and other Electron apps

- Mattermost: `~/Library/Application Support/Mattermost/config.json` (`enableMetrics`, `enableSentry`, `viewLimit`, hardware acceleration).
- Teams: check that it's the new universal build, not Teams classic. Its data is protected; if it misbehaves, the user clears the cache from Finder.

### SDKs, build tools and caches

- .NET: `dotnet --list-sdks` and `--list-runtimes` against Step 2. Keep the newest patch of each major version in use plus the latest SDK. Deleting needs `sudo` → hand the command to the user.
- Gradle: `~/.gradle/gradle.properties` (`org.gradle.daemon.idletimeout`), `~/.gradle/wrapper/dists` against the wrapper versions in use.
- Homebrew: `brew cleanup --prune=all`.
- Old Playwright browsers (`~/Library/Caches/ms-playwright`, keep the newest), Postman's `ShipIt` update leftovers, the caches of uninstalled apps.
- Apps unused for months: remove the app, its data (`~/.<app>`, `Application Support`, `Preferences`, `Caches`, `Logs`) and its lines in `~/.zshrc` and `~/.bash_profile`; also its `cask` in `git/Brewfile`.

### Background apps

Login items and LaunchAgents: say what each one does and how much it uses. Corporate security software (antivirus, EDR) isn't touched; suggest asking IT to exclude `~/Projects`, `~/.gradle`, `~/.m2`, `~/.nuget` and Docker.

## Step 4 — Present findings

One section per app, plain sentences, in the user's language:

- **Remove**, grouped by reason (stack not used, duplicate, built-in, risk).
- **Doubtful**: listed, not touched.
- **Install**: only what fills a real gap from Step 2.
- **Config issues**, with the current value and the proposed one.
- What needs the app closed, `sudo` or a Finder step.
- Disk space that can be reclaimed, and the current swap.

End with one question naming every action and its target.

## Step 5 — Apply

- Back up each file to the session scratchpad first.
- Apply per app, in the order the user closes them.
- Verify every change by reading it back: the extension list diff, `disabled_plugins.txt`, `-Xmx` lines, `docker system df`, `dotnet --list-sdks`, `zsh -n ~/.zshrc`.
- Remind the user that the Trash must be emptied to free the space.

## Step 6 — Back up into this repo

- Run the `sync-configuration` skill for the tracked files: `vscode/settings.json`, `git/Brewfile` (VS Code extensions and casks), `gradle/gradle.properties`, `spicetify/config-xpui.ini`, `shell/zshrc` (keep the per-machine mise/jenv exception).
- Edit `firefox/user.js` in the repo directly.
- Record the new targets of untracked apps (JetBrains, DBeaver, Docker, Mattermost, Spotify, .NET) in their `DEV_SETUP.md` sections.
- Don't commit without the user's explicit approval for that commit.
