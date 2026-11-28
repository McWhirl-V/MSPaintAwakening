#!/usr/bin/env bash
set -euo pipefail

# One-click Movie Maker recording & export helper for Godot 4.3 / 4.4
# Usage:
#   ./record_and_export.sh                # Record 60fps demo video (demo.avi + demo.mp4 if ffmpeg installed)
#   ./record_and_export.sh export-mac     # Export runnable macOS .app (requires Godot export templates)
#   ./record_and_export.sh export-win     # Export runnable Windows .exe (requires Godot export templates)

GODOT_BIN="${GODOT_BIN:-}"
if [[ -z "$GODOT_BIN" ]]; then
  if command -v godot >/dev/null 2>&1; then
    GODOT_BIN="godot"
  elif [[ -x "/Applications/Godot.app/Contents/MacOS/Godot" ]]; then
    GODOT_BIN="/Applications/Godot.app/Contents/MacOS/Godot"
  else
    echo "Godot 4 binary not found. Set GODOT_BIN=/path/to/Godot and re-run."
    exit 1
  fi
fi

MODE="${1:-record}"
mkdir -p build

case "$MODE" in
  record)
    echo "Recording 60fps demo video via Godot Movie Maker (press Esc or close window after bow)..."
    "$GODOT_BIN" --path . --write-movie build/demo.avi --fixed-fps 60 --quit-after 3100
    if command -v ffmpeg >/dev/null 2>&1 && [[ -f build/demo.avi ]]; then
      echo "Converting build/demo.avi -> build/demo.mp4 (H.264, ready for Twitter/X)..."
      ffmpeg -y -i build/demo.avi -c:v libx264 -pix_fmt yuv420p -crf 18 -c:a aac -b:a 192k build/demo.mp4
      echo "Done! Video saved to build/demo.mp4"
    else
      echo "Done! Raw movie saved to build/demo.avi"
    fi
    ;;
  export-mac)
    echo "Exporting macOS runnable app to build/MSPaintAwakening.zip..."
    "$GODOT_BIN" --headless --path . --export-release "macOS" build/MSPaintAwakening_macOS.zip
    ;;
  export-win)
    echo "Exporting Windows runnable exe to build/MSPaintAwakening.exe..."
    "$GODOT_BIN" --headless --path . --export-release "Windows Desktop" build/MSPaintAwakening.exe
    ;;
  *)
    echo "Unknown mode: $MODE (use: record | export-mac | export-win)"
    exit 1
    ;;
esac
