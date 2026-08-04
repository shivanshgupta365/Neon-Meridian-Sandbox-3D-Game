# Releasing Neon Meridian

## Release Storage Policy

Source, tests, Blender inputs, asset records, and packaging scripts live in the
private Git repository. Large distributables such as `.dmg`, `.app`, and
Windows exports belong in GitHub Releases, not Git history. This keeps source
recoverable and cloneable while preserving durable download links.

## Prerequisites

- Godot 4.7.1 and matching export templates.
- Blender for rebuilding original source models when necessary.
- GitHub CLI authenticated to the intended private organization or user.
- A clean understanding of any uncommitted work; do not package unreviewed
  changes by accident.

## Build And Validate

From the repository root:

```sh
./scripts/test_native.sh
./scripts/soak_traffic_30m.sh --diagnostic --ticks=600
./scripts/package_macos_dmg.sh
```

The package script invokes native tests, creates the Godot export, produces a
branded DMG, and mount-checks the app bundle. Confirm no Godot parser/runtime
errors, expected bundle identifier, expected version, custom icon, and an
Applications shortcut inside the mounted image.

## GitHub Release Procedure

1. Update `CHANGELOG.md`, export version, and release notes.
2. Commit and push the source state.
3. Compute a SHA-256 for the DMG.
4. Create a tag and GitHub Release, attaching the DMG as a release asset.
5. Verify the private release URL and download the artifact from GitHub.

Example:

```sh
shasum -a 256 "godot/builds/macos/Neon Meridian 0.1.1.dmg"
gh release create v0.1.1 \
  "godot/builds/macos/Neon Meridian 0.1.1.dmg#Neon Meridian 0.1.1.dmg" \
  --title "Neon Meridian 0.1.1" \
  --notes-file docs/releases/v0.1.1.md
```

## 0.1.1 Artifact

- File: `Neon Meridian 0.1.1.dmg`
- SHA-256:
  `6bb660b3d73ceababd230fc006d2c45e209834d80ebc19928341120a539238f2`
- Bundle ID: `com.neonmeridian.game`
- Signing state: unsigned development distribution.

Unsigned builds may require the recipient to Control-click and choose **Open**
the first time. Do not describe a build as notarized unless both signing and
Apple notarization verification completed for that exact artifact.

## Recovery

If the original machine is unavailable, clone this private repository, install
the documented Godot/Blender toolchain, and use the release page to retrieve
the previous DMG. The package script is the source of truth for regenerating
future artifacts. Keep `godot/ASSET_LEDGER.md` and release checksums with the
source so release provenance survives local disk loss.
