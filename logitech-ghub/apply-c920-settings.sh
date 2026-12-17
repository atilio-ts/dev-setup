#!/usr/bin/env bash
# Assigns the C920 webcam exposure slot to G HUB's built-in "Streaming" exposure
# preset (auto exposure + frame-rate priority). Every other C920 slot keeps the
# G HUB defaults (focus auto, zoom 100, image settings neutral, white balance auto).
set -euo pipefail

GHUB_DIR="$HOME/Library/Application Support/LGHUB"
DB="$GHUB_DIR/settings.db"
BACKUP_DIR="$HOME/lghub-backup-$(date +%Y%m%d-%H%M%S)"

[[ -f "$DB" ]] || { echo "G HUB settings DB not found at $DB. Install G HUB and open it once with the C920 plugged in." >&2; exit 1; }

GHUB_PATTERN='/Applications/lghub\.app/'

relaunch() {
  local status=$?
  open -a lghub || true
  if [[ $status -ne 0 ]]; then
    echo "Failed; G HUB relaunched.${BACKUP_TAKEN:+ Backup: $BACKUP_DIR}" >&2
  fi
}
trap relaunch EXIT

echo "Stopping G HUB (UI, agent, tray)..."
for pid in $(pgrep -u "$(id -u)" -f "$GHUB_PATTERN" || true); do
  kill "$pid" 2>/dev/null || true   # lghub_updater runs as root and is left alone; it does not write settings.db
done
wait_ghub_exit() {
  for _ in $(seq "$1"); do
    pgrep -u "$(id -u)" -f "$GHUB_PATTERN" >/dev/null || return 0
    sleep 1
  done
  return 1
}
if ! wait_ghub_exit 10; then
  echo "G HUB did not quit; forcing it..."
  for pid in $(pgrep -u "$(id -u)" -f "$GHUB_PATTERN" || true); do
    kill -KILL "$pid" 2>/dev/null || true
  done
fi
if ! wait_ghub_exit 5; then
  echo "G HUB is still running after a forced quit; nothing was changed." >&2
  exit 1
fi

mkdir -p "$BACKUP_DIR"
cp -p "$DB"* "$BACKUP_DIR/"
BACKUP_TAKEN=1
echo "Backup: $BACKUP_DIR"

python3 -I - "$DB" <<'EOF'
import json, sqlite3, sys

db = sys.argv[1]
con = sqlite3.connect(db)
raw = con.execute("select file from data where _id=1").fetchone()[0]
settings = json.loads(raw)

cards = settings["cards"]["cards"]
preset = [c for c in cards
          if c.get("deviceSignature") == "CAMERA.c920"
          and c.get("attribute") == "EXPOSURE_SETTINGS"
          and c.get("name") == "WEBCAM_PRESET_STREAMING"]
if len(preset) != 1:
    sys.exit(f"Expected one C920 WEBCAM_PRESET_STREAMING exposure card, found {len(preset)}")
preset = preset[0]
if preset["exposureSettings"].get("priority") != "PRIORITY_FRAME_RATE":
    sys.exit(f"Streaming preset no longer uses frame-rate priority: {preset['exposureSettings']}")

changed = 0
for profile in settings["profiles"]["profiles"]:
    for a in profile.get("assignments", []):
        if a["slotId"].startswith("CAMERA.c920.") and a["slotId"].endswith(":EXPOSURE_SETTINGS"):
            a["cardId"] = preset["id"]
            changed += 1
if changed == 0:
    sys.exit("No C920 exposure slot found. Open G HUB once with the C920 plugged in, then rerun.")

out = json.dumps(settings, indent="\t")
con.execute("update data set file=? where _id=1", (out.encode() if isinstance(raw, bytes) else out,))

check = json.loads(con.execute("select file from data where _id=1").fetchone()[0])
slots = [a for p in check["profiles"]["profiles"] for a in p.get("assignments", [])
         if a["slotId"].startswith("CAMERA.c920.")]
ok = all(a["cardId"] == preset["id"] for a in slots if a["slotId"].endswith(":EXPOSURE_SETTINGS"))
if not ok or con.execute("pragma quick_check").fetchone()[0] != "ok":
    con.rollback()
    sys.exit("Verification failed before commit; settings.db left unchanged")
con.commit()
con.execute("pragma wal_checkpoint(TRUNCATE)")
print(f"Updated {changed} C920 exposure slot(s) to {preset['id']} (WEBCAM_PRESET_STREAMING)")
for a in slots:
    print(f"  {a['slotId']} -> {a['cardId']}")
con.close()
EOF

echo "Done. G HUB relaunches now. In G HUB: C920 > Exposure should show the Streaming preset."
