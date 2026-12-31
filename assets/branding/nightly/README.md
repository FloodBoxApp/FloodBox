# Flood Box Nightly branding

This artwork is the violet Nightly identity from the Nightly icon-project
archive. It is intentionally kept separate from the red stable branding in
`assets/branding` so release channels remain visually distinguishable.

## Source files

- `flood-box-nightly-icon.svg`: primary rounded-square icon.
- `flood-box-nightly-adaptive.svg`: adaptive icon artwork with safe margins.
- `flood-box-nightly-mark.svg`: monochrome foreground mark using `currentColor`.
- `social-preview.svg`: 1280 × 640 GitHub/social preview.
- `icon-sheet.svg` and `icon-sheet.png`: construction, mask, monochrome, size,
  palette and name-lockup reference sheet.
- `social-preview.png`: raster GitHub/social preview.

## Palette

| Name | Hex |
| --- | --- |
| Night violet | `#4B2FD6` |
| Midnight | `#1A0F4A` |
| Foam | `#F3F0FF` |
| Ink | `#0D0920` |

Raster exports in `icon/` are generated from the SVG sources. The multi-size
Windows ICO is used by `package.blood` for Nightly executable metadata. macOS
packaging should generate an ICNS from the 512 px PNG; Linux packaging should
use the PNGs for desktop metadata.
