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
- [ImageMagick](https://imagemagick.org/) 6 or 7. The script uses `magick`
  (ImageMagick 7) when it is installed and falls back to `convert`
  (ImageMagick 6).

macOS:

```bash
brew install exiftool imagemagick
```

Debian/Ubuntu, including under WSL:

```bash
sudo apt install libimage-exiftool-perl imagemagick
```

Ubuntu 24.04 LTS ships ImageMagick 6 and Ubuntu 26.04 LTS ships ImageMagick 7.
Both work without any configuration.

On Linux the stamp uses the first of these fonts that is installed: Liberation
Sans Bold, DejaVu Sans Bold or Ubuntu Bold. A minimal install (typical for a
fresh WSL distro) may have none, in which case the script prints a warning and
falls back to ImageMagick's default font. For a clean stamp:

```bash
sudo apt install fonts-dejavu-core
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
| `FONT` | Path to a `.ttf`/`.ttc` file to use. When unset: Arial Bold on macOS, or on Linux the first installed of Liberation Sans Bold, DejaVu Sans Bold and Ubuntu Bold |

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
- **Skips photos with no capture date** rather than inventing one, and photos
  ImageMagick cannot decode. Either way it says which photo and why, then
  carries on with the rest.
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
