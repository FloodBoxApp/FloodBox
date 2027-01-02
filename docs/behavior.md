# Flood Box behavior

## Window types

Flood Box will use four distinct window surfaces. They belong to the same
application and should share application state and feature services rather than
behaving as separate applications.

- **Application:** the standard, full desktop window and primary workspace. The
  first native window and navigation layout are implemented.
- **Tray:** the operating-system tray icon and its native context menu. The
  action contract is defined, but the platform tray adapter is not implemented.
- **Expanded tray:** a popup window for activity and quick actions. Its native
  floating-panel surface and initial UI are implemented; opening it from the
  actual tray icon awaits the tray adapter.
- **Overlay:** on-screen surfaces for notifications, progress, status and
  controls. The native overlay surface and initial status/control previews are
  implemented; feature-specific overlay content remains future work.

The Tray is the operating-system tray icon and its native context menu. The
Expanded tray is a separate Flood Box popup surface opened by left-clicking the
tray icon. Right-clicking the icon opens the native context menu, which includes
the command to exit Flood Box.

## Window and background behavior

- The four window types must be available on Windows, macOS and Linux. Their
  appearance and user-visible behavior should be consistent across platforms;
  native integration details may differ where operating systems require it.
- Closing the Application window hides it instead of terminating Flood Box. The
  shared runner uses explicit quit policy, so hiding every window does not itself
  end the process. The tray adapter is still required to restore the app after
  the main window has been hidden.
- Left-clicking the tray icon must open the Expanded tray. Right-clicking must
  open the native tray context menu. Choosing Exit from that menu must fully
  terminate the application and remove its tray icon. These tray interactions
  are not wired yet; the expanded tray can currently be opened from the
  Application window's Quick access action.
- The Expanded tray closes when it loses focus by default. The Settings view
  allows the user to disable this behavior. This preference currently lives in
  memory for the current session and is not persisted between launches.
- Overlay input preference is configurable as Automatic, Click-through or
  Interactive. Automatic makes notification, progress and status overlays
  click-through, while controls overlays receive pointer input. The setting is
  currently session-only. The native OverlayHud is non-key, so interactive
  overlays currently support pointer interaction rather than keyboard focus.

## Cross-platform window architecture

Flood Box uses one shared application state and behavior layer, with small native
platform adapters for operating-system window and tray integration. The shared
layer owns window state, settings and application actions. Platform adapters own
tray icon registration, native context menus, popup anchoring, overlay window
flags and other OS-specific lifecycle details. Avoid separate application
implementations or emulating native tray behavior with an ordinary application
window.

The platform adapters must preserve the same user-visible contract on Windows,
macOS and Linux. Where a platform or desktop environment imposes a limitation,
document it and provide the closest consistent behavior rather than silently
dropping the feature.

Blood 0.0.26 does not provide a system-tray icon or native tray-context-menu API;
those require platform adapters outside the current `ui` host. Its Wayland host
uses compositor-managed layer-shell placement and cannot guarantee exact
tray-relative popup positioning. The Expanded tray must retain the same content
and actions, using the best available placement on that desktop.

## Version and release channels

The `Stable` branch is the manually promoted stable line. `Nightly` is the active
development branch. Pre-release versions use `MAJOR.MINOR.PATCH-a` through
`-g`; after `-g`, increment the patch number and restart at `-a`. Stable release
versions omit the suffix. Starting a new development series after a stable
release increments the patch number and restarts at `-a`. See
`docs/release-policy.md` for branch, tag,
packaging and update-feed behavior.

The Settings view lets the user select the Stable or Nightly update stream. The
preference is independent of the installed executable: the installed app name
and icon continue to identify the current build until another build is installed.
The selection is stored in `release-stream` under the user's configuration
directory (`APPDATA` on Windows, otherwise `XDG_CONFIG_HOME` when set or
`HOME/.config`). Missing or invalid values default to the installed build's
stream. The updater checks the selected stream at startup, when the stream
changes, and when the user requests a manual check. It verifies the release
manifest and package Sigstore bundles with the embedded Sigstore verifier, checks
the package SHA-256 digest, stages the update and restarts the application after
the user selects Install. Failed validation or download leaves the existing
application in place.

Stable and Nightly use the same neutral gray/black application UI. Their names
and icons remain distinct; channel-specific icon artwork does not change the UI
palette.

## Application

- Launching Flood Box opens its native Application window.
- The Application includes the home view, a sidebar for tool navigation and a
  Settings view with General, Overlay and Updates pages.
- The sidebar and the Updates page show the installed version and build number.
  Builds not produced by the release workflow are labelled `local build`, and
  any published build counts as an update for them. After a successful check,
  the Updates page also shows the latest published build number.
- The Expanded tray has its own native floating-panel window, with activity
  status and quick actions.
- The Overlay has its own native HUD window. The Settings view can preview a
  passive status overlay or an interactive controls overlay.
- Selecting transcription, conversion or compression updates the current view
  and clearly marks the tool as coming soon.
- Common colors, typography, panels and button states are defined in
  `ui/presets.blood`. Window geometry and native surface behavior are defined in
  `window_presets.blood`.
- Window and overlay settings currently reset when the application restarts.
- The current starter exposes tool entry points only. It does not yet process
  files, run transcription or create archives.
- When implemented, each tool owns its inputs, progress, result, cancellation
  and error states.
- Long-running work must not block the window event loop.
- Jobs must report progress and support cancellation when the underlying
  operation allows it.
- File operations never silently overwrite an existing destination.
- Errors identify the affected file and the reason the operation failed.

## Transcription (planned)

- Accept supported audio and video files as input.
- Let the user choose an installed local model and transcription options.
- Show processing progress and allow cancellation where supported.
- Export transcript text and timestamped formats when available.
- Work offline after the model has been installed.

## Conversion (planned)

- Identify the input format and offer only compatible output formats.
- Preserve the source file unless the user explicitly requests deletion.
- Write to a user-selected destination and avoid accidental overwrite.
- Report conversion failures without leaving a partial output presented as
  successful.

## Compression (planned)

- Support creating and extracting supported archive formats.
- Show the selected files and destination before starting an operation.
- Prevent path traversal when extracting untrusted archives.
- Report skipped, failed and completed entries separately.

## Platform and packaging requirements

- Provide native builds for Windows, macOS and Linux.
- Ship required native runtime libraries with the application or link them
  statically where licensing and platform rules permit.
- Do not require users to install a language runtime or command-line tools.
- Keep large optional AI models outside the base application package.
