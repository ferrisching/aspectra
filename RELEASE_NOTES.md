# Aspectra 1.0.0

[English](RELEASE_NOTES.md) | [简体中文](RELEASE_NOTES.zh-CN.md)

Aspectra is a macOS menu-bar utility for creating custom-aspect-ratio virtual displays with HiDPI (2x) rendering for remote desktop software.

## Highlights

- Arbitrary aspect ratios from 1:2 to 3.6:1.
- HiDPI rendering for every mode exposed by the app.
- Logical resolutions from 800×600 up to the 4K-class envelope.
- Supports 3840×2160, 3840×2400, 2160×3840, and 2880×2880.
- Menu-bar mode switching, custom resolutions, presets, and `aspectra://` automation.
- Optional automatic main-display behavior and per-user login launch.
- Default English UI with optional Simplified Chinese, plus a configurable resolution label in the menu bar.

## Installation

1. Download `Aspectra-1.0.0.dmg`.
2. Mount it and run `Install.command`. If Gatekeeper blocks the script, right-click it and choose Open.
3. The app installs to `~/Applications/Aspectra.app` with a per-user LaunchAgent.
4. Run `Uninstall.command` to remove the app and LaunchAgent.

The ZIP package contains the same installer. See `INSTALL.txt` for detailed instructions and `README.md` for quick-start usage.

## Requirements

- macOS 14 or later.
- Validated only on Apple Silicon with macOS 27.2.1. Intel Macs and older macOS versions have not been verified; support across the full macOS 14+ range is not claimed.
- Uses the private CoreGraphics `CGVirtualDisplay` API; future macOS compatibility is not guaranteed.
- The menu UI defaults to English, with Simplified Chinese available under Language. Show Resolution is enabled by default and can hide the resolution text next to the menu-bar icon.

## Known Limitations

- The app is ad-hoc signed and not notarized with Developer ID. A downloaded copy may be blocked by Gatekeeper. Only open it if you trust the source; right-clicking and choosing Open is preferred.
- 4K HiDPI uses roughly 33–37 million backing pixels and can be expensive for remote capture. For everyday remote use, 1680×1050 to 2560×1440 is recommended.
- Quitting Aspectra or logging out removes the virtual display.
- Both a normal cold reboot and controlled power-loss recovery have been validated on the development Mac, including automatic startup and remote-desktop reconnection. The optional headless guide is not an installation requirement.

For unattended reboots, power restoration, FileVault, and automatic login, see `docs/HEADLESS.md`. For validation details and remaining checks, see `docs/TESTING.md`.

## Checksums

To verify only the DMG you downloaded (the checksum file also lists the ZIP, which is not required):

```bash
grep 'Aspectra-1.0.0.dmg$' SHA256SUMS-1.0.0.txt | shasum -a 256 -c -
```
