# Contributing

Thank you for considering a contribution to Flood Box.

## Before starting

- Search existing issues and pull requests before opening a duplicate.
- For a substantial change, open a discussion or issue first so the intended behavior can be agreed on.
- Keep changes focused. Avoid unrelated formatting or generated-file churn.
- Do not include credentials, private data, proprietary assets or files that you do not have permission to redistribute.

## Development setup

Install Blood `0.0.26` and the native prerequisites for your platform. See the root [README](../README.md#build-from-source) and [release policy](../docs/release-policy.md).

Run the relevant checks before submitting:

```sh
blood check
blood test
blood lint
```

For application builds, run `blood build -o flood-box`. Windows and macOS are the native build lanes; Linux currently runs checks and VM-backed tests while native linking remains blocked.

## Pull requests

- Explain the problem and the behavior change.
- Include steps to reproduce and verify bug fixes.
- Add or update tests when behavior changes.
- Update documentation when commands, user-visible behavior or support status changes.
- Include screenshots for visual changes when useful.
- Confirm that the PR does not add secrets or unlicensed assets.

The project is under active development. Maintainers may ask for changes, defer work, or close proposals that do not fit the current direction.

## Code of conduct

Participation is governed by the [Code of Conduct](CODE_OF_CONDUCT.md).
