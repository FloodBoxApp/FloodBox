<div align="center">
  <img src="assets/branding/nightly/icon/flood-box-nightly-512.png" width="128" height="128" alt="Flood Box Nightly application icon">
  <h1>Flood Box Nightly</h1>
  <p>A cross-platform native toolbox for everyday tools, utilities, and workflows.</p>
  <p>
    <a href="https://github.com/FloodBoxApp/FloodBox/releases/tag/stable-test-latest">Stable channel</a> ·
    <a href="https://github.com/FloodBoxApp/FloodBox/releases/tag/nightly-latest">Nightly channel</a> ·
    <a href="https://huggingface.co/FloodBox">Hugging Face</a> ·
    <a href="https://github.com/FloodBoxApp/FloodBox/discussions">Discussions</a>
  </p>
  <p>
    <a href="https://github.com/FloodBoxApp/FloodBox/actions/workflows/ci.yml?query=branch%3AStable"><img src="https://img.shields.io/github/actions/workflow/status/FloodBoxApp/FloodBox/ci.yml?branch=Stable&label=Stable%20CI" alt="Stable CI"></a>
    <a href="https://github.com/FloodBoxApp/FloodBox/actions/workflows/ci.yml?query=branch%3ANightly"><img src="https://img.shields.io/github/actions/workflow/status/FloodBoxApp/FloodBox/ci.yml?branch=Nightly&label=Nightly%20CI" alt="Nightly CI"></a>
    <a href="https://github.com/FloodBoxApp/FloodBox/releases"><img src="https://img.shields.io/github/v/release/FloodBoxApp/FloodBox?include_prereleases&label=latest%20pre-release" alt="Latest pre-release"></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-blue.svg" alt="Apache-2.0 license"></a>
    <a href="https://github.com/FloodBoxApp/FloodBox/search?l=blood"><img src="https://img.shields.io/badge/language-Blood-9b3b48" alt="Blood"></a>
    <a href="https://github.com/FloodBoxApp/FloodBox/tree/Nightly/scripts"><img src="https://img.shields.io/badge/language-PowerShell-2671be" alt="PowerShell"></a>
    <a href="https://github.com/FloodBoxApp/FloodBox/tree/Nightly/tools/sigstore-verifier"><img src="https://img.shields.io/badge/language-Go-00add8" alt="Go"></a>
    <a href="https://github.com/FloodBoxApp/FloodBox/tree/Nightly/.github/workflows"><img src="https://img.shields.io/badge/language-Shell-4eaa25" alt="Shell"></a>
  </p>
</div>

Flood Box is written in [Blood](https://github.com/Blood-Language/Blood) and is intended to ship as a self-contained native application for Windows, macOS and Linux.

> **Development status:** Flood Box is in active development. Nightly builds are experimental. The Stable update channel currently publishes a test pre-release, not a production stable release. Linux native packaging is not available yet.

## Downloads

| Channel | Windows x64 | macOS arm64 | Linux |
| --- | --- | --- | --- |
| Stable test | [Windows assets](https://github.com/FloodBoxApp/FloodBox/releases/tag/stable-test-latest) | [macOS assets](https://github.com/FloodBoxApp/FloodBox/releases/tag/stable-test-latest) | Not available |
| Nightly | [Windows assets](https://github.com/FloodBoxApp/FloodBox/releases/tag/nightly-latest) | [macOS assets](https://github.com/FloodBoxApp/FloodBox/releases/tag/nightly-latest) | Not available |

The Stable test release page points to the current `stable-test-latest` pre-release and is intended for testing the Stable updater stream. Production Stable releases are not enabled until the native Linux build and runtime gate is met. Nightly is rebuilt on pushes to the `Nightly` branch; use its release page for the current versioned filenames.

Release packages include SHA-256 checksums and Sigstore signature bundles. See the [release policy](docs/release-policy.md) for channel behavior, verification details and platform limitations.

## What is included

Flood Box uses a shared native multi-window shell with these window types:

- **Application:** the standard full application window.
- **Tray:** a compact context surface for status and quick actions.
- **Expanded tray:** a pop-up opened from the system tray.
- **Overlay:** an on-screen surface for notifications and other overlays.

The current UI includes tool navigation, session-level window settings, an activity panel and window previews. Audio transcription, file conversion and compression are planned tool areas; their processing features are not implemented yet. System-tray integration and Linux native packaging also remain in progress.

## Platform support

| Platform | CI | Release packages | Notes |
| --- | --- | --- | --- |
| Windows x64 | Native checks, tests, lint and build | EXE, MSI, ZIP | Blood's Windows compiler support is experimental. |
| macOS arm64 | Native checks, tests, lint and build | DMG, ZIP, TAR.GZ | Current packages are unsigned and not notarized. |
| Linux x64 | Checks, VM tests and lint | Not yet available | Native linking is blocked by an upstream Blood dependency packaging issue. |

## Languages and tooling

The project uses Blood for the application, PowerShell for release/version tooling, Go for the embedded Sigstore verifier, and shell scripts for CI/release automation. GitHub's [language breakdown](https://github.com/FloodBoxApp/FloodBox) is based on Linguist's detection of tracked files; Blood source may not appear in that generated breakdown.

## Build from source

Install the Blood `0.0.26` toolchain and the native build prerequisites for your platform, then run:

```sh
blood check
blood test
blood lint
blood build -o flood-box
```

On Windows the executable is emitted as `flood-box.exe`.

The desktop UI needs Xcode Command Line Tools 16.3+ on macOS. Linux native builds need Clang 19+, Vulkan, wgpu-native 29 and the Wayland/XCB, FreeType, HarfBuzz and Fontconfig development libraries. Windows x86-64 builds need Clang, the MSVC C++ Build Tools and the Windows SDK.

## Contributing

Bug reports, feature proposals, documentation improvements and code contributions are welcome. Read [CONTRIBUTING.md](.github/CONTRIBUTING.md) before opening a pull request. Please use the issue forms for actionable bug reports and feature requests, and use [Discussions](https://github.com/FloodBoxApp/FloodBox/discussions) for questions and broader ideas.

## Community and security

- [Code of Conduct](.github/CODE_OF_CONDUCT.md)
- [Security policy](.github/SECURITY.md)
- [Support](.github/SUPPORT.md)
- [Contributing guide](.github/CONTRIBUTING.md)
- [Credits and third-party assets](CREDITS.md)
- [Release policy](docs/release-policy.md)

## License

Flood Box is licensed under the [Apache License 2.0](LICENSE). Third-party dependencies and assets remain subject to their own licenses and attribution requirements; see [CREDITS.md](CREDITS.md).
