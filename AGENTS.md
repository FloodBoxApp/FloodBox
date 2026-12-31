This is a Blood package (`package.blood` + `.blood` files). Follow the existing
Blood syntax and package conventions; do not introduce another language or
runtime for application code without a concrete requirement.

## Before changing code

- Read the relevant source, tests and behavior documentation first.
- Run `blood guide` for language laws and `blood guide std` for exact standard
  library signatures. Do not guess APIs or syntax.
- Keep the implementation small. Do not add layers, dependencies, configuration
  or extension points until a real feature needs them.
- Keep each behavior and source of truth in one place. Prefer pure functions
  for logic that can be tested without opening the native UI.
- Keep UI rendering separate from state transitions and file-processing work.
  UI event handlers should update state or dispatch work, not perform long
  operations on the window event loop.
- Preserve source files by default. File operations must validate inputs,
  avoid silent overwrites and report failures without presenting partial
  output as success.
- Update `docs/behavior.md` when observable behavior or a user-facing contract
  changes. Mark planned behavior clearly; do not describe placeholders as
  working features.
- Treat `Package.version` in `package.blood` as the single version source. Use
  `scripts/version.ps1` for version transitions and keep stable releases on
  `Stable` and pre-releases on `Nightly`.
- Use `scripts/set-channel.ps1` to switch or validate stable/Nightly branding;
  keep channel palettes and product metadata in `assets/branding/channels.json`.

## Verification

- Run `blood check` and `blood test` after edits; both auto-sync disk.
- Run `blood lint` and `git diff --check` before finishing.
- Add regression tests for bug fixes and tests for new behavior, including
  relevant invalid-input and failure cases.
- Report checks that could not be run and any remaining platform limitations.
