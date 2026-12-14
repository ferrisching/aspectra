# Maintainer Release Guide

This document is for maintainers preparing a public Aspectra release. It is not required for users installing the app.

## Pre-release Checklist

- Update `CFBundleVersion` and `CFBundleShortVersionString` in `Info.plist`.
- Review both `README.md` and `README.zh-CN.md`, including their language links.
- Update both `RELEASE_NOTES.md` and `RELEASE_NOTES.zh-CN.md`.
- Review both `package/INSTALL.txt` and `package/INSTALL.zh-CN.txt`.
- Confirm that `docs/HEADLESS*.md` clearly presents security-sensitive configuration as optional.
- Confirm that `docs/TESTING*.md` distinguishes completed validation from remaining checks.
- Run a real cold-reboot acceptance test before claiming unattended reboot support.
- Validate the app UI and menu-bar icon on the target macOS version.
- Run `bash -n` on all shell scripts and `plutil -lint Info.plist`.
- Verify the app with `codesign --verify --deep --strict build/Aspectra.app`.
- Verify `vtool -show-build build/Aspectra.app/Contents/MacOS/Aspectra` reports `minos 14.0`.
- Ensure no same-named DMG volume is mounted before running `package.sh`; packaging aborts rather than detaching an existing volume.
- Confirm that the packaged README links to `https://github.com/ferrisching/aspectra/releases` before running `package.sh`.

## Build Packages

From the repository root:

```bash
./build.sh
./package.sh
```

`package.sh` rebuilds the app before packaging and creates:

- `dist/Aspectra-<version>.dmg`
- `dist/Aspectra-<version>.zip`
- `dist/SHA256SUMS-<version>.txt`

The DMG contains only `Aspectra.app`, an `Applications` drop target, and hidden layout resources. The advanced ZIP contains the app, installer and uninstaller, bilingual installation instructions, release notes, both README languages, advanced documentation, license, and icon resources.

Verify checksums:

```bash
cd dist
shasum -a 256 -c SHA256SUMS-<version>.txt
```

Mount the DMG and verify the centered drag-install layout. Test first-launch LaunchAgent creation and the in-app uninstall flow before uploading it.

## Create a GitHub Release

The release script defaults to a **draft** release. It uploads release assets but does not commit or push source code.

```bash
./release-gh.sh --repo OWNER/REPO --dry-run
./release-gh.sh --repo OWNER/REPO
./release-gh.sh --repo OWNER/REPO --publish
```

If a GitHub remote is already configured, `--repo` can be omitted. The equivalent manual command for version 1.0.1 is:

```bash
./package.sh
gh release create v1.0.1 \
  dist/Aspectra-1.0.1.dmg \
  dist/Aspectra-1.0.1.zip \
  dist/SHA256SUMS-1.0.1.txt \
  --title "Aspectra 1.0.1" \
  --notes-file RELEASE_NOTES.md
```

Uploading release assets is a remote write operation that creates a tag and release. Review the draft and its download links before publishing.

## Signing and Distribution

- Current development builds are ad-hoc signed and not notarized. Document this prominently for users.
- Prefer the right-click Open workaround in user documentation. Present `xattr` only as an advanced option for users who trust the source.
- For a smooth public installation experience, sign with Developer ID, notarize with `xcrun notarytool`, and staple the ticket before packaging.
- Keep release assets out of Git history. Regular Git files are limited to 100 MB; release assets can be up to 2 GiB each.
- Perform a formal project-name and trademark review before broad distribution. A quick App Store name search is not a legal clearance.

## Post-release Checks

- Download the DMG from the published release and test it on a separate user account or Mac if available.
- Confirm checksums and release notes.
- Confirm that the advanced guides are reachable from the README links.
- Check README commands and links from the perspective of a user who downloaded only the DMG, not the source repository.
- Track compatibility reports separately for macOS versions and remote desktop clients.
