#!/usr/bin/env bash
# Turns a raw screen recording into the clips used by the README and the website.
#
#   scripts/make-demo-media.sh <recording.mov> <name> [crop]
#
#   name   output base name, e.g. "detect" -> site/media/detect.mp4, .gif, .jpg
#   crop   optional ffmpeg crop "w:h:x:y" in pixels of the recording
#
# Pauses where nothing changes are shortened (SQUEEZE=4 keeps one frame in five),
# and the last frame is held for a moment before the clip loops.
# Record with:  screencapture -v -k -V <seconds> raw.mov   (or QuickTime › New Screen Recording)
set -euo pipefail
cd "$(dirname "$0")/.."

IN="$1"; NAME="$2"; CROP="${3:-}"
OUT="site/media"; mkdir -p "$OUT"
WIDTH="${WIDTH:-1280}"   # site video width
GIFW="${GIFW:-800}"      # README GIF width
FPS="${FPS:-30}"

PRE="fps=${FPS},mpdecimate=hi=768:lo=320:frac=0.5:max=${SQUEEZE:-4},setpts=N/${FPS}/TB"
[[ -n "$CROP" ]] && PRE="crop=${CROP},${PRE}"
HOLD="tpad=stop_mode=clone:stop_duration=1.5"

# Site: H.264 MP4, no audio, starts playing as soon as it loads.
ffmpeg -y -loglevel error -i "$IN" -an \
  -vf "${PRE},fps=${FPS},scale=${WIDTH}:-2:flags=lanczos,${HOLD}" \
  -c:v libx264 -preset slow -crf 26 -pix_fmt yuv420p -movflags +faststart \
  "$OUT/$NAME.mp4"

# Poster: last frame, shown before the video loads and to people who prefer reduced motion.
ffmpeg -y -loglevel error -sseof -0.1 -i "$OUT/$NAME.mp4" -frames:v 1 -q:v 3 "$OUT/$NAME.jpg"

# README: GIF with a per-clip palette.
ffmpeg -y -loglevel error -i "$OUT/$NAME.mp4" \
  -vf "fps=12,scale=${GIFW}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=sierra2_4a:diff_mode=rectangle" \
  "$OUT/$NAME.gif"

ls -lh "$OUT/$NAME".{mp4,jpg,gif} | awk '{print $5, $NF}'
