# Flood Box

Flood Box is a cross-platform native toolbox for everyday media and file tasks.
It is written in [Blood](https://github.com/anomalyco/blood) and is intended to
ship as a self-contained executable for Windows, macOS and Linux.

## Branding

Editable icon, mark and social-preview artwork lives in
[`assets/branding`](assets/branding/README.md). The directory includes SVG
sources, desktop PNG sizes, a multi-resolution Windows ICO and a 1280 × 640
social preview. The Windows ICO is embedded in the executable through Blood's
package metadata. The current UI API does not expose a runtime window-icon
setting; macOS still needs an ICNS asset and Linux desktop-entry icon packaging.

Stable and Nightly keep distinct app names and icons. Both use the same neutral
gray/black interface palette. Nightly's separate icon artwork and social preview
live in [`assets/branding/nightly`](assets/branding/nightly/README.md).
`assets/branding/channels.json` is the channel configuration source;
`scripts/set-channel.ps1` generates the Blood branding constants and executable
icon metadata for a selected channel.

## Planned tools

- Audio transcription (ASR), including local model inference.
- File conversion across common document, image, audio and video formats.
- File compression and archive creation/extraction.
- A growing set of small utilities that fit naturally into the toolbox.

## Native window shell

The UI uses one shared multi-window application runner. The Application,
Expanded tray and Overlay have separate native window presets and share the same
application state. The first UI includes tool navigation, session-level window
settings, an activity panel and status/control overlay previews.

The system tray icon and native context menu still need platform adapters, so
tray clicks and background-window restoration are not available yet. The
transcription, conversion and compression screens are also entry points only;
their processing features are not implemented.

## Versioning and releases

`Stable` is the manually promoted stable branch. `Nightly` is the active
development branch and publishes a rolling pre-release on each push. Beta
versions use `MAJOR.MINOR.PATCH-a` through `-g`; after `-g`, the patch number
increments and the letter series restarts. Stable releases omit the suffix.
See [the release policy](docs/release-policy.md) for the bump helper, tag rules,
package formats and update-feed status. Stable releases wait until the basic app
builds and launches on Windows, macOS and Linux.

Settings lets users choose the Stable or Nightly update stream. The selection is
saved in the user's configuration directory and is independent of the installed
app identity. Flood Box checks for updates on startup, when the stream changes,
and on demand. It verifies the release manifest and package signatures and
checks the package digest before offering installation. Windows and macOS
packages can stage the update and restart the app. Linux update packages remain
unavailable until the Linux native build is fixed. The Stable stream currently
uses the explicitly labelled `stable-test-latest` pre-release feed.

## Build and test

Install the Blood `0.0.26` toolchain and the native build prerequisites for your
platform, then run:

```sh
blood check
blood test
blood lint
blood build -o flood-box
```

On Windows the executable is emitted as `flood-box.exe`.

The desktop UI needs Xcode Command Line Tools 16.3+ on macOS. Linux native builds
need Clang 19+, Vulkan, wgpu-native 29 and the Wayland/XCB, FreeType, HarfBuzz
and Fontconfig development libraries. Windows x86-64 builds need Clang, the MSVC
C++ Build Tools and the Windows SDK; Blood's Windows target is still
experimental.

## Distribution goal

"Dependencyless" means users should not need to install a language runtime,
package manager, Python, FFmpeg, or a separate service to use the shipped app.
Native libraries and model runtimes can be compiled or bundled into platform
builds. Optional large ASR models will be downloaded or imported by the user
and stored locally; they are not practical to embed in the base installer.

Format support and model support will be documented per tool. Each feature
should expose its capabilities and report unsupported formats clearly.

## Platform support

GitHub Actions runs checks, VM-backed tests and lint on Linux x86-64. Native
builds and tests run on Windows x86-64 and macOS arm64. Linux native linking is
currently blocked by Blood 0.0.26 refusing compiler depfiles for its fetched
native UI package; the Linux job avoids claiming a native build until that
upstream package-isolation issue is resolved. Blood's Windows compiler support
is experimental in the 0.x series, so Windows CI is an explicit compatibility
gate rather than a claim of a fully mature compiler target.
