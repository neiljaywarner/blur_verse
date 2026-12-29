#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARTIFACT_DIR="${ARTIFACT_DIR:-/opt/cursor/artifacts}"
DISPLAY_NUM="${DISPLAY_NUM:-99}"
WIDTH=1280
HEIGHT=720
RAW_MP4="/tmp/blur_verse_demo_raw.mp4"
FINAL_MP4="$ARTIFACT_DIR/blur_verse_demo.mp4"
GIF_PATH="$ROOT/doc/blur_verse_demo.gif"

mkdir -p "$ARTIFACT_DIR" "$ROOT/doc"

# Build before capture so the MP4 is the demo itself, not the compile wait.
cd "$ROOT/example"
flutter pub get
flutter build linux --debug

cleanup() {
  if [[ -n "${FFMPEG_PID:-}" ]] && kill -0 "$FFMPEG_PID" 2>/dev/null; then
    kill -INT "$FFMPEG_PID" 2>/dev/null || true
    wait "$FFMPEG_PID" 2>/dev/null || true
  fi
  if [[ -n "${XVFB_PID:-}" ]] && kill -0 "$XVFB_PID" 2>/dev/null; then
    kill "$XVFB_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

Xvfb ":$DISPLAY_NUM" -screen 0 "${WIDTH}x${HEIGHT}x24" -nocursor >/tmp/blur_verse_xvfb.log 2>&1 &
XVFB_PID=$!
sleep 1
export DISPLAY=":$DISPLAY_NUM"

ffmpeg -y -video_size "${WIDTH}x${HEIGHT}" -framerate 30 -f x11grab -i ":$DISPLAY_NUM" \
  -an -c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 23 \
  "$RAW_MP4" >/tmp/blur_verse_ffmpeg.log 2>&1 &
FFMPEG_PID=$!
sleep 1

cd "$ROOT/example"
flutter test integration_test/blur_verse_flow_test.dart -d linux --dart-define=DEMO_RECORDING=true

kill -INT "$FFMPEG_PID"
wait "$FFMPEG_PID" || true
FFMPEG_PID=""

# Drop the empty desktop that precedes the Flutter window. A mouse cursor on a
# black frame can fool blackdetect, so trim from the first bright UI frame.
START="$(
  ffmpeg -i "$RAW_MP4" -vf "fps=10,scale=32:18,format=gray" -f rawvideo - 2>/dev/null \
    | python3 -c '
import sys
data = sys.stdin.buffer.read()
frame = 32 * 18
start = 0.0
for i in range(0, len(data), frame):
    chunk = data[i:i+frame]
    if len(chunk) < frame:
        break
    if sum(chunk) / frame > 40:
        # Skip the first paint, which can still show an unbound blur label.
        start = (i // frame) / 10.0 + 0.4
        break
print(f"{start:.2f}")
'
)"
# -ss after -i is frame-accurate; input seeking can leave a black keyframe.
ffmpeg -y -i "$RAW_MP4" -ss "$START" \
  -an -c:v libx264 -pix_fmt yuv420p -preset veryfast -crf 20 \
  -movflags +faststart \
  "$FINAL_MP4"

ffmpeg -y -i "$FINAL_MP4" \
  -vf "fps=8,scale=960:-1:flags=lanczos,palettegen" \
  /tmp/blur_verse_palette.png
ffmpeg -y -i "$FINAL_MP4" -i /tmp/blur_verse_palette.png \
  -lavfi "fps=8,scale=960:-1:flags=lanczos[x];[x][1:v]paletteuse" \
  "$GIF_PATH"

ls -lh "$FINAL_MP4" "$GIF_PATH"
ffprobe -v error -select_streams v:0 -show_entries stream=width,height,duration -of default=nw=1 "$FINAL_MP4"
