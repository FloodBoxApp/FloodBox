# Versioning and releases

## Release channels and branches

| Branch or tag | Purpose | Update policy |
| --- | --- | --- |
| `Stable` | Stable line | Updated manually from work that is ready to promote. It is not automatically merged from `Nightly`. |
| `Nightly` | Active development line | Receives ongoing changes and is periodically synchronized with maintenance fixes, documentation and workflow updates from `Stable`. Every push runs the release build and refreshes the rolling `nightly-latest` pre-release. It may be unstable. |
| `vMAJOR.MINOR.PATCH-a` through `-g` | Versioned beta/pre-release | Published from a commit on `Nightly`. |
| `vMAJOR.MINOR.PATCH` | Stable release | Published from a commit on `Stable` when manually tagged. |

`Stable` is the stable source branch, not a promise that every commit is a public
stable release. Promotion from `Nightly` to `Stable` is a deliberate manual step.

## Keeping branches in sync

Merge `Stable` into `Nightly` when Stable receives fixes, release tooling,
community documentation or other changes that should also be present in the
development line. Do not reset `Nightly` to `Stable`: preserve Nightly-only
changes, its prerelease version and its channel identity. After merging, restore
the `-a` through `-g` version in `package.blood` and run
`scripts/set-channel.ps1 -Channel nightly` so `branding.blood` and the Windows
package metadata remain Nightly-specific. Changes from `Nightly` reach `Stable`
only through deliberate promotion.

## Version format

`Package.version` in `package.blood` is the single source of truth. Versions use
Semantic Versioning notation:

```text
MAJOR.MINOR.PATCH
MAJOR.MINOR.PATCH-a  through  MAJOR.MINOR.PATCH-g
```

The hyphen marks the pre-release suffix. The letter is restricted to `a` through
`g`; there are no other suffixes. Examples:

- `0.1.0-a`: first beta build in the current small-change series.
- `0.1.0-d`: fourth beta revision in that series.
- `0.1.0-g`: final lettered revision before the patch number advances.
- `0.1.1-a`: next small-change series after `0.1.0-g`.
- `0.1.1`: stable release promoted from the `0.1.1` beta series.

Version components have these meanings:

- **Major:** a major product milestone or a breaking change. Increment major,
  then reset minor and patch to zero and start at `-a`.
- **Minor:** a big feature or substantial product change. Increment minor,
  reset patch to zero and start at `-a`.
- **Patch:** the small-change series. Once `-g` is used, increment patch and
  restart at `-a`. After a stable release, the next development series also
  increments patch before restarting at `-a`.
- **Letter:** a tiny revision within a patch series, such as a small UI change,
  wording adjustment or focused fix. Advance one letter at a time.

Stable releases omit the pre-release letter. Promoting `0.1.1-g` produces
`0.1.1`; it does not increment the version again. The next development series
then starts at `0.1.2-a`. More generally, running `next-prerelease` from a
stable `MAJOR.MINOR.PATCH` starts `MAJOR.MINOR.(PATCH+1)-a`.

## Version helper

Run these commands from the repository root in PowerShell:

```powershell
# Validate the version on the active development branch.
./scripts/version.ps1 -Action validate -Channel nightly

# Advance the letter; after -g or a stable release, increment PATCH and return to -a.
./scripts/version.ps1 -Action next-prerelease -Write

# Start the next substantial feature series.
./scripts/version.ps1 -Action next-minor -Write

# Start the next major product series.
./scripts/version.ps1 -Action next-major -Write

# Promote the current beta candidate to a stable version.
./scripts/version.ps1 -Action release -Write

# Run the version transition and invalid-input tests.
./scripts/version.ps1 -Action self-test
```

The helper changes only `Package.version` when `-Write` is supplied. CI validates
that `Stable` has a stable version and `Nightly` has an `-a` through `-g`
pre-release version.

Channel identity is defined once in `assets/branding/channels.json`. The
`scripts/set-channel.ps1` helper applies or validates the product name,
release-channel identifier and executable icon for either channel. Both
channels use the single shared neutral gray/black UI palette in that file. CI
applies the branch's identity before checking and building; the release
workflow applies the identity selected by the release tag.

## Publishing

- A push to `Nightly` builds Windows and macOS packages, then replaces the
  rolling `nightly-latest` GitHub pre-release. The manifest's build field and
  commit identify each rolling update even when the displayed beta version is
  unchanged.
- A versioned beta tag, for example `v0.1.1-c`, must point to a commit on
  `Nightly`. Pushing the tag creates an immutable versioned pre-release.
- A stable tag, for example `v0.1.1`, must point to a commit on `Stable`. Pushing
  that tag creates a stable GitHub release. Creating a stable tag is the manual
  publish action; the workflow never merges `Nightly` into `Stable`.
- The release workflow checks that the tag exactly matches `Package.version`
  and that the tagged commit is reachable from the correct branch.

## Package formats and current platform gates

| Platform | Configured release outputs | Remaining gates |
| --- | --- | --- |
| Windows x64 | Standalone `.exe`, `.msi`, `.zip` | Authenticode signing requires a Windows code-signing certificate. |
| macOS arm64 | `.app` bundle in `.dmg` and `.zip`, plus a `.tar.gz` binary archive | The current bundle is unsigned. Distribution outside development requires Developer ID signing and notarization credentials. |
| Linux x64 | Not published yet | The current Blood 0.0.26 Linux native link is blocked by its fetched UI package's compiler-depfile isolation behavior. Once fixed, add `.AppImage`, `.deb`, `.rpm`, `.tar.gz` and `.zip` packages. |

The release workflow generates SHA-256 checksums and Sigstore keyless signature
bundles (`.sigstore.json`) for release files and `update-manifest.json`. These
attest the published file contents; they do not replace operating-system code
signing or notarization.

The MSI workflow currently pins WiX 5.0.2, which was verified against the
installer source. WiX 7 requires an explicit EULA acceptance before command-line
builds, so CI does not accept that agreement automatically. Revisit the WiX
upgrade as a deliberate project decision.

## Stable release gate

Flood Box remains on beta/pre-release versions until the basic application
builds, launches and performs its basic window interactions on Windows, macOS
and Linux. A successful VM-only Linux test run is not a Linux native build and
does not satisfy this gate. The current Linux native-linking blocker therefore
keeps the project in pre-release status until it is resolved and verified.
The release workflow currently rejects production stable tags for this reason.
Windows and macOS beta/Nightly packages remain publishable. A separately
dispatched `stable-test-latest` pre-release from `Stable` is available for
testing the Stable update stream; it is not a production stable release.

## Update feeds

The release manifest is designed as the app's channel feed:

- Stable test feed: `https://github.com/FloodBoxApp/FloodBox/releases/download/stable-test-latest/update-manifest.json`
- Nightly: `https://github.com/FloodBoxApp/FloodBox/releases/download/nightly-latest/update-manifest.json`

After the Linux native build/runtime gate is cleared, the production Stable feed
will switch to
`https://github.com/FloodBoxApp/FloodBox/releases/latest/download/update-manifest.json`.

Each release attaches `update-manifest.json`, which records the channel, version,
build, commit, asset platform, download URL, SHA-256 digest and Sigstore bundle
URL. The installed application checks the selected stream at startup, allows
manual checks and rechecks when the stream changes. Users confirm installation
from Settings. The updater verifies the manifest and downloaded ZIP with the
embedded Sigstore verifier, checks SHA-256, stages the package, replaces the running
application after it exits, and restarts it. Windows and macOS are the currently
packaged updater targets; Linux packages and updater support remain blocked by
the native build limitation.

## Promotion checklist

1. Finish and validate the candidate on `Nightly`.
2. Manually promote the reviewed commit to `Stable`.
3. On `Stable`, run `scripts/set-channel.ps1 -Channel stable` to restore the red
   stable identity, then run the `release` helper action to remove the suffix.
4. Commit the version and stable-branding changes, then run the stable CI checks.
5. Create and push the matching `vMAJOR.MINOR.PATCH` tag from `Stable`.
6. Confirm the GitHub release assets, checksum list and Sigstore bundles.
