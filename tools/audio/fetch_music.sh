#!/usr/bin/env bash
# Fetch CC0 music tracks (FreePD archive, CC0 1.0) and transcode to web-friendly OGG Vorbis.
set -euo pipefail
cd "$(dirname "$0")/../.."
OUT="assets/audio/music"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
UA="Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/120 Safari/537.36"

fetch() { # name url
  curl -sSL --retry 3 -A "$UA" -o "$TMP/$1.mp3" "$2"
  ffprobe -v error -show_entries format=duration,bit_rate -of csv=p=0 "$TMP/$1.mp3" | sed "s/^/  $1: /"
}

echo "Downloading CC0 music (freepd.cn archive)..."
fetch title "https://freepd.cn/api/music/53636f72696e672f44657365727420466f782e6d7033"      # Desert Fox — Rafael Krux
fetch stage "https://freepd.cn/api/music/53636f72696e672f46756e6b7920456e65726779204c6f6f702e6d7033" # Funky Energy Loop — Kevin MacLeod
fetch invincible "https://freepd.cn/api/music/456c656374726f6e69632f46697265776f726b732e6d7033"  # Fireworks — Alexander Nakarada
fetch victory "https://freepd.cn/api/music/457069632f46616e6661726520582e6d7033"                  # Fanfare X — Alexander Nakarada

ffmpeg -y -v error -i "$TMP/title.mp3" -c:a libvorbis -q:a 4 "$OUT/title.ogg"
ffmpeg -y -v error -i "$TMP/stage.mp3" -c:a libvorbis -q:a 4 "$OUT/stage.ogg"
# Shortened, fade-baked invincibility loop (title is ~3 min; the power-up lasts 12 s)
ffmpeg -y -v error -i "$TMP/invincible.mp3" -t 31 -af "afade=t=in:st=0:d=0.15,afade=t=out:st=29.2:d=1.8" -c:a libvorbis -q:a 5 "$OUT/invincible.ogg"
# Victory cue with a musical tail
ffmpeg -y -v error -i "$TMP/victory.mp3" -t 24 -af "afade=t=in:st=0:d=0.1,afade=t=out:st=21.5:d=2.5" -c:a libvorbis -q:a 5 "$OUT/victory.ogg"
ls -lh "$OUT"
