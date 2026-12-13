#!/bin/zsh
# Installs Claude Router and the "Claude 2" and "Claude 3" icons into ~/Applications and puts the
# icons in the Dock right after Claude. Run again to update them.
set -euo pipefail
REPO="$(cd "$(dirname "$0")" && pwd)"
APPS="$HOME/Applications"
CLAUDE="/Applications/Claude.app"
WINDOWS=(2 3)   # the extra windows: "Claude 2", "Claude 3"

[ -d "$CLAUDE" ] || { echo "No $CLAUDE — install the Claude app first."; exit 1; }
command -v swiftc >/dev/null || { echo "No swiftc — install the Command Line Tools: xcode-select --install"; exit 1; }
mkdir -p "$APPS"
TMP="$(mktemp -d -t claude-router)"
trap 'rm -rf "$TMP"' EXIT

# 1. The router
pkill -x "Claude Router" 2>/dev/null || true
"$REPO/build.sh"

# 2. An icon per extra window: the launcher script with the window's profile folder, its own copy
#    of sync-profile.sh and Claude's icon with the window number
swiftc -O "$REPO/badge-icon.swift" -o "$TMP/badge-icon" -framework AppKit
for N in $WINDOWS; do
  LAUNCHER="$APPS/Claude $N.app"
  sed -e "s|__PROFILE__|Claude-$N|" -e "s|__NAME__|Claude $N|" "$REPO/launcher.applescript" > "$TMP/launcher.applescript"
  if [ -d "$LAUNCHER" ]; then
    osacompile -o "$LAUNCHER/Contents/Resources/Scripts/main.scpt" "$TMP/launcher.applescript"
  else
    osacompile -o "$LAUNCHER" "$TMP/launcher.applescript"
    plutil -replace CFBundleIdentifier -string "local.claude$N.launcher" "$LAUNCHER/Contents/Info.plist"
  fi
  cp "$REPO/sync-profile.sh" "$LAUNCHER/Contents/Resources/sync-profile.sh"
  "$TMP/badge-icon" "$CLAUDE/Contents/Resources/electron.icns" "$LAUNCHER/Contents/Resources/applet.icns" "$N"
  # the script icon from Assets.car would win over applet.icns
  plutil -remove CFBundleIconName "$LAUNCHER/Contents/Info.plist" 2>/dev/null || true
  rm -f "$LAUNCHER/Contents/Resources/Assets.car"
  codesign --force --sign - "$LAUNCHER"
  touch "$LAUNCHER"
  /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$LAUNCHER"
done

# 3. The icons in the Dock right after Claude. A second Claude icon kept in the Dock opens the main
#    window, so it is removed. Icons already in the Dock stay where they are. The Dock restarts
#    to pick up the new pictures.
defaults export com.apple.dock "$TMP/dock.plist"
CHANGED="$(/usr/bin/python3 -I - "$TMP/dock.plist" "$APPS" $WINDOWS <<'EOF'
import plistlib, sys
from urllib.parse import quote, unquote
path, apps, numbers = sys.argv[1], sys.argv[2], sys.argv[3:]
with open(path, "rb") as f:
    dock = plistlib.load(f)
tiles = dock.get("persistent-apps", [])

def url(tile):
    return unquote(tile.get("tile-data", {}).get("file-data", {}).get("_CFURLString", ""))

claude = "file:///Applications/Claude.app/"
first = next((i for i, t in enumerate(tiles) if url(t) == claude), None)
new = [t for i, t in enumerate(tiles) if url(t) != claude or i == first]
pos = first if first is not None else len(new) - 1
for n in numbers:
    target = f"{apps}/Claude {n}.app/"
    at = next((i for i, t in enumerate(new) if url(t) == "file://" + target), None)
    if at is None:
        pos += 1
        new.insert(pos, {"tile-type": "file-tile", "tile-data": {
            "file-data": {"_CFURLString": "file://" + quote(target), "_CFURLStringType": 15},
            "file-label": f"Claude {n}", "file-type": 41}})
    else:
        pos = at
if new != tiles:
    dock["persistent-apps"] = new
    with open(path, "wb") as f:
        plistlib.dump(dock, f)
    print("changed")
EOF
)"
[ "$CHANGED" = changed ] && defaults import com.apple.dock "$TMP/dock.plist"
killall Dock

# 4. Start the router
open -g "$APPS/Claude Router.app"

echo
echo "Done. The extra Claude windows are the \"Claude 2\" and \"Claude 3\" icons in the Dock and in ~/Applications."
echo "Check: \"$APPS/Claude Router.app/Contents/MacOS/Claude Router\" --status"
