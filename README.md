# photo-date-stamp

Burn each photo's original capture date into the visible image, so the date
survives printing, screenshots and upload forms that strip metadata. Built for
submitting dated photographic evidence to offices that need to see when each
photo was taken.

The date comes straight from the camera's EXIF `DateTimeOriginal` field. It is
never typed in or guessed.

![Example: "Taken: 30/11/2026 14:05  IMG_0001.jpg" stamped in the bottom-right corner](docs/example.jpg)

## Requirements

- [ExifTool](https://exiftool.org/)
- [ImageMagick 7](https://imagemagick.org/) (`magick`)

```bash
brew install exiftool imagemagick
```

## Usage

```bash
./burn-date.sh [-o OUTDIR] [-n] PHOTO_OR_FOLDER...
```

| Option | Meaning |
|---|---|
| `-o OUTDIR` | Where to write stamped copies (default `./stamped`) |
| `-n` | Leave the original filename off the stamp |

| Environment variable | Default |
|---|---|
| `DATE_FMT` | `%d/%m/%Y %H:%M` (strftime format) |
| `FONT` | `/System/Library/Fonts/Supplemental/Arial Bold.ttf` (falls back to ImageMagick's default if missing) |

Example:

```bash
./burn-date.sh -o stamped ~/Pictures/evidence
DATE_FMT='%Y-%m-%d %H:%M' ./burn-date.sh -n photo1.jpg photo2.heic
```

## What it does

- Reads `DateTimeOriginal` with ExifTool.
- Writes a copy of each photo to the output folder as `<name>_dated.jpg`, with
  the date (and optionally the filename) in the bottom-right corner as white
  text on a dark box, sized to the image's resolution.
- Rotates phone photos upright (`-auto-orient`). Nothing else is changed.
- **Never modifies originals.**
- **Skips photos with no capture date** rather than inventing one.
- Appends a row per photo to `manifest.csv`: original filename, capture date,
  SHA-256 of the original and the stamped filename. This lets anyone match a
  stamped copy to its unaltered original.

Folders are scanned one level deep for `.jpg`, `.jpeg`, `.heic`, `.png`,
`.tif` and `.tiff` files.

## Explaining it to the recipient

[`METHOD.txt`](METHOD.txt) is a short plain-language description of how the
dates were added, suitable for sending alongside the photos.

## Caveats

- The stamped date is only as accurate as the device's clock when the photo was
  taken, and is shown in that device's local time.
- EXIF data can be edited. The stamp shows what the file records, not proof of
  when the photo was taken. Keep the originals.
