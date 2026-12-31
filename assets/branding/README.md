# Flood Box branding

The SVG files in this directory are the editable source assets. Raster files
are generated from these sources for operating systems and distribution sites.

## Files

- `flood-box-icon.svg`: primary rounded-square application icon.
- `flood-box-adaptive.svg`: safe-zone mark for adaptive icon masks.
- `flood-box-mark.svg`: standalone monochrome mark; set `currentColor` when used.
- `social-preview.svg`: 1280 × 640 GitHub/social preview source.
- `icon/`: PNG sizes for desktop environments and an ICO for Windows.
- `social-preview.png`: raster social preview.

## Colors

| Name | Hex |
| --- | --- |
| Flood red | `#E12D44` |
| Maiden blood | `#5A0715` |
| Foam | `#FFF3EE` |
| Ink | `#1E0A0E` |

Keep the SVG sources as the source of truth. Regenerate raster variants when
the icon changes. The Windows ICO contains multiple resolutions; Linux can
use the PNG variants. macOS packaging still needs an ICNS generated from the
PNG icon set on macOS.

The current Blood UI starter does not expose a separate per-window icon API.
The Windows ICO is embedded in the executable through `package.blood`, and
Windows uses it as the app's default native window icon. macOS packaging still
needs an ICNS export, and Linux desktop packages need desktop-entry icon metadata.

The separate violet Nightly identity lives in `nightly/`.
The channel artwork is used for app/package identity only. Stable and Nightly
share the neutral gray/black UI palette defined in `channels.json`.
