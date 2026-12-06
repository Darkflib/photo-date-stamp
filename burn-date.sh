#!/usr/bin/env bash
# burn-date.sh — stamp each photo's original capture date (EXIF DateTimeOriginal)
# into the visible image, writing copies to an output folder.
#
# Originals are never modified. A manifest.csv is written alongside the copies
# listing each original's filename, capture date and SHA-256 hash, so every
# stamped copy can be traced back to an unaltered original.
#
# Requires: exiftool, ImageMagick 6 (`convert`) or 7 (`magick`)
#   macOS:          brew install exiftool imagemagick
#   Debian/Ubuntu:  sudo apt install libimage-exiftool-perl imagemagick
#
# Usage:
#   ./burn-date.sh [-o OUTDIR] [-n] PHOTO_OR_FOLDER...
#     -o OUTDIR   where to write stamped copies (default: ./stamped)
#     -n          don't include the original filename in the stamp
#
# Env overrides: FONT (path to .ttf/.ttc), DATE_FMT (strftime, default %d/%m/%Y %H:%M)

set -euo pipefail

OUTDIR="./stamped"
SHOW_NAME=1
FONT="${FONT:-}"
DATE_FMT="${DATE_FMT:-%d/%m/%Y %H:%M}"

die() { echo "burn-date.sh: $*" >&2; exit 1; }
usage() { sed -n '2,/^$/{/^$/d;p;}' "$0"; }
missing() {
  die "$1 not found in PATH. Install it with:
  macOS:         brew install $2
  Debian/Ubuntu: sudo apt install $3"
}

while getopts "o:nh" opt; do
  case "$opt" in
    o) OUTDIR="$OPTARG" ;;
    n) SHOW_NAME=0 ;;
    *) usage; exit 1 ;;
  esac
done
shift $((OPTIND - 1))
[ $# -gt 0 ] || { usage; exit 1; }

command -v exiftool >/dev/null || missing "exiftool" exiftool libimage-exiftool-perl
MAGICK="$(command -v magick || command -v convert)" || missing "ImageMagick (magick or convert)" imagemagick imagemagick

if command -v sha256sum >/dev/null; then
  sha256() { sha256sum "$1"; }
elif command -v shasum >/dev/null; then
  sha256() { shasum -a 256 "$1"; }
else
  missing "sha256sum or shasum" coreutils perl
fi

if [ -n "$FONT" ] && [ ! -f "$FONT" ]; then
  die "FONT is set to '$FONT' but that file does not exist"
fi
if [ -z "$FONT" ]; then
  for FONT in "/System/Library/Fonts/Supplemental/Arial Bold.ttf" \
              /usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf \
              /usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf \
              /usr/share/fonts/truetype/ubuntu/Ubuntu-B.ttf; do
    if [ -f "$FONT" ]; then break; fi
  done
  if [ ! -f "$FONT" ]; then
    FONT=""
    echo "burn-date.sh: warning: no TrueType font found, falling back to ImageMagick's default font." >&2
    echo "  Debian/Ubuntu: sudo apt install fonts-dejavu-core" >&2
    echo "  or set FONT to the path of any installed .ttf/.ttc file" >&2
  fi
fi

mkdir -p "$OUTDIR"
MANIFEST="$OUTDIR/manifest.csv"
[ -f "$MANIFEST" ] || echo "original_file,date_taken,sha256_original,stamped_file" > "$MANIFEST"

ok=0; skipped=0

stamp() {
  local src="$1"
  local base; base="$(basename "$src")"
  local stem="${base%.*}"

  # Capture date straight from the camera's EXIF. No date -> skip, never guess.
  local taken
  taken="$(exiftool -s3 -d "$DATE_FMT" -DateTimeOriginal "$src" 2>/dev/null || true)"
  if [ -z "$taken" ] || [[ "$taken" == 0000* ]]; then
    echo "SKIP  $src  (no DateTimeOriginal in EXIF)" >&2
    skipped=$((skipped + 1)); return
  fi

  local label="Taken: $taken"
  [ "$SHOW_NAME" -eq 1 ] && label="$label   $base"

  # Size text relative to the image so it's legible on any resolution.
  local w h
  if ! read -r w h < <("$MAGICK" "$src" -auto-orient -format '%w %h\n' info: | head -1); then
    echo "SKIP  $src  (ImageMagick could not decode it, see its message above)" >&2
    skipped=$((skipped + 1)); return
  fi
  local long=$(( w > h ? w : h ))
  local pt=$(( long * 28 / 1000 )); [ "$pt" -lt 14 ] && pt=14
  local pad=$(( pt / 2 ))

  local out="$OUTDIR/${stem}_dated.jpg"
  "$MAGICK" "$src" -auto-orient \
    ${FONT:+-font "$FONT"} -pointsize "$pt" \
    -gravity SouthEast -fill white -undercolor '#000000B0' \
    -annotate +"$pad"+"$pad" " $label " \
    -quality 92 "$out"

  local hash; hash="$(sha256 "$src" | cut -d' ' -f1)"
  printf '"%s","%s",%s,"%s"\n' "$base" "$taken" "$hash" "$(basename "$out")" >> "$MANIFEST"
  echo "OK    $src  ->  $out  ($taken)"
  ok=$((ok + 1))
}

for arg in "$@"; do
  if [ -d "$arg" ]; then
    while IFS= read -r -d '' f; do stamp "$f"; done < <(
      find "$arg" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.heic' \
        -o -iname '*.png' -o -iname '*.tif' -o -iname '*.tiff' \) -print0 | sort -z)
  elif [ -f "$arg" ]; then
    stamp "$arg"
  else
    echo "SKIP  $arg  (not found)" >&2; skipped=$((skipped + 1))
  fi
done

echo "Done: $ok stamped, $skipped skipped. Manifest: $MANIFEST"
