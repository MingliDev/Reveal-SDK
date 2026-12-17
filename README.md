# Reveal-SDK SwiftPM package

Swift Package Manager manifest for the vendored Reveal Server binary.

## Consuming

Add `https://github.com/MingliDev/Reveal-SDK.git` as a Swift package dependency and
link the `RevealServer` product.

The server framework is a debugger-only dynamic framework: link it weakly in the
app (`-weak_framework RevealServer`) and use Reveal's
`integrate_revealserver.sh` script phase to strip it from non-Debug device
builds. See `tong-shu-almanac-2017` for the reference integration.

Versions are tagged `1.<RevealVersion>.0` (for example `1.59.0` so a
`from: "1.0.0"` / up-to-next-major requirement can pick up later Reveal
versions without changing the requirement).

## Publishing a new version

Put the new official zip at the repo root as `RevealServer-<version>.zip`, then
run:

```bash
scripts/release.sh /path/to/RevealServer-60.zip
```

The script validates the zip, commits and pushes it via Git LFS, computes the
SwiftPM checksum, updates `Package.swift` with the immutable zip commit URL,
and pushes the manifest plus tag `1.60.0`.

Set `REVEAL_APP_WORKSPACE=/path/to/App.xcworkspace` to refresh an app's resolved
packages after tagging.
