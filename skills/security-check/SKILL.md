---
name: security-check
version: 1.0.0
description: |
  Periodic security check of this Mac: system protections, antivirus, proxies
  and sharing, credential file permissions, backups, startup programs, and
  what is new since the last accepted run (startup items, open ports,
  unverified apps, extensions, Homebrew taps). Read-only first; fixes only
  what the user approves. Use for "revisá si la compu está segura", "¿tengo
  algún virus?", or once a month. For speed or disk space use optimize-setup.
trigger: /security-check
allowed-tools:
  - Bash
  - Read
---

# security-check

Check this Mac for signs of malware and weak settings, explain the findings in plain words, and fix what the user approves. Run it from the root of `dev-setup`.

## Rules

- **Check first, change nothing** until the user has seen the findings and approved each fix.
- **Never claim the Mac is clean.** The script looks at settings, signatures and startup items; it does not scan file contents. Say "no signs found" and what was not checked.
- **Never invent a cause.** If the origin of a finding is unknown, say so and how to find out.
- **Never print secrets or read credential files.** Only their permissions matter here.
- **`sudo` commands go to the user**, who runs them in a terminal. Verify the result afterwards.
- **Keep the output out of the repo.** It lists private hosts and installed software. It goes to the scratchpad, and the baseline to `~/.local/state/security-check/`.

## Step 1 — Run the check

```bash
skills/security-check/scripts/check.sh > <scratchpad>/security.txt
```

It takes about a minute, most of it on app signatures. Read the whole file afterwards:

- `!!` needs attention, `??` could not be checked, `ok` is fine. Report every `??`: it is not a pass.
- `!! new:` is something that was not in the accepted baseline. `gone:` is usually an uninstall or an app that was closed.
- `?? could not read:` means a permission is missing or there is no internet. Those entries are left out of the comparison, and `--accept` refuses to save until a run reads everything.
- `?? no process names listed`: find the antivirus processes (`ps -axo comm`), confirm them with the user and write one name per line in `~/.local/state/security-check/antivirus.txt`.
- The first run has no baseline and prints the full inventory: go through all of it.

## Step 2 — Investigate each `!!`

Find out what it is before reporting it:

- **New startup item, helper or cron job:** which app owns it (`codesign -dv --verbose=2 <program>`) and whether the user installed it recently (`brew list --cask`).
- **App without Apple verification:** not malware by itself. Apps patched on purpose (Spotify with Spicetify) and small open source apps show up here. `Unnotarized Developer ID` can also be a failed online lookup: run `spctl -a -vv -t exec <app>` again before reporting it. Check the signer and where it was installed from. If it is unknown, look for the addresses and credential names it contains with `strings`.
- **Proxy on:** the browser's traffic may go through that address. Ask whether work needs it before turning it off.
- **Open to the network:** identify the process. AirPlay (`AirPlay`, ports 5000 and 7000) and `rapportd` belong to macOS. A dev server with no password is a risk on a shared Wi-Fi.
- **New `hosts` line:** a familiar site pointing to an unknown address is a strong sign of tampering.

`lsof` without `sudo` only shows the user's own processes. If something looks wrong, ask the user to run `sudo lsof -nP -iTCP -sTCP:LISTEN`. In the same way, only the user's own configuration profiles are listed: `sudo profiles list -all` shows the system ones.

If something looks like real malware, stop there: do not delete it. Tell the user to disconnect from the network, run a full antivirus scan and, on a work machine, contact their IT team.

## Step 3 — Report

In the user's language, short and without jargon:

1. The verdict in one sentence.
2. What to improve, most important first: what it is, what could happen, what to do.
3. What was not checked.
4. One approval question naming each change.

Example of a finding:

> **The display never turns off.** If you walk away, anyone can use the Mac. Run `sudo pmset -a displaysleep 10` to turn it off after 10 minutes.

Remind the user of what the script cannot do:

- **Full antivirus scan.** Some antivirus apps have no Dock icon and are not named after the brand: look for them in `/Applications`.
- **Firefox add-ons**, in `about:addons`. macOS blocks the terminal from reading that profile.

## Step 4 — Fix what was approved

| Finding | Fix | Who runs it |
|---|---|---|
| Firewall off | `sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setglobalstate on` | user |
| Stealth mode off | `sudo /usr/libexec/ApplicationFirewall/socketfilterfw --setstealthmode on` | user |
| Display never turns off | `sudo pmset -a displaysleep 10` | user |
| Credential file open to others | `chmod 600 <file>`, `chmod 700 <folder>` | this skill |
| Automatic proxy not needed | `networksetup -setautoproxystate <service> off` (`on` to undo) | this skill |
| No backup | System Settings → General → Time Machine, with an encrypted external disk | user |
| Encryption, updates, sharing, guest account | System Settings | user |

Save a copy of any file or crontab in the scratchpad before editing it. Run the check again and confirm that each fixed `!!` is gone.

## Step 5 — Accept the new state

Only when the user recognizes everything listed as new:

```bash
skills/security-check/scripts/check.sh --accept
```

It saves the last inventory as the baseline, so the next run shows only what changed. Never accept an item that is still unexplained: it would stop showing up.
