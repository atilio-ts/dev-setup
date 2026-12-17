#!/usr/bin/env bash
# Assigns the C920 webcam exposure slot to G HUB's built-in "Streaming" exposure
# preset (auto exposure + frame-rate priority). Every other C920 slot keeps the
# G HUB defaults (focus auto, zoom 100, image settings neutral, white balance auto).
set -euo pipefail

GHUB_DIR="$HOME/Library/Application Support/LGHUB"
DB="$GHUB_DIR/settings.db"
BACKUP_DIR="$HOME/lghub-backup-$(date +%Y%m%d-%H%M%S)"

[[ -f "$DB" ]] || { echo "G HUB settings DB not found at $DB. Install G HUB and open it once with the C920 plugged in." >&2; exit 1; }

echo "Stopping G HUB (UI, agent, tray)..."
for pid in $(pgrep -f "/Applications/lghub.app" || true); do
  kill "$pid" 2>/dev/null || true   # lghub_updater runs as root and is left alone; it does not write settings.db
done
sleep 4

mkdir -p "$BACKUP_DIR"
cp -p "$DB"* "$BACKUP_DIR/"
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
con.commit()
con.execute("pragma wal_checkpoint(TRUNCATE)")
if con.execute("pragma quick_check").fetchone()[0] != "ok":
    sys.exit("settings.db failed quick_check after the update; restore the backup")

check = json.loads(con.execute("select file from data where _id=1").fetchone()[0])
slots = [a for p in check["profiles"]["profiles"] for a in p.get("assignments", [])
         if a["slotId"].startswith("CAMERA.c920.")]
assert all(a["cardId"] == preset["id"] for a in slots if a["slotId"].endswith(":EXPOSURE_SETTINGS"))
print(f"Updated {changed} C920 exposure slot(s) to {preset['id']} (WEBCAM_PRESET_STREAMING)")
for a in slots:
    print(f"  {a['slotId']} -> {a['cardId']}")
con.close()
EOF

open -a lghub
echo "G HUB relaunched. In G HUB: C920 > Exposure should show the Streaming preset."
