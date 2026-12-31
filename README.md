# Flood Box

Flood Box is a cross-platform native toolbox for everyday media and file tasks.
It is written in [Blood](https://github.com/anomalyco/blood) and is intended to
ship as a self-contained executable for Windows, macOS and Linux.

## Planned tools

- Audio transcription (ASR), including local model inference.
- File conversion across common document, image, audio and video formats.
- File compression and archive creation/extraction.
- A growing set of small utilities that fit naturally into the toolbox.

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
