# Validation Record

[English](TESTING.md) | [简体中文](TESTING.zh-CN.md)

This document records validation performed during development. It is not a compatibility guarantee for other Macs, operating systems, or remote desktop clients.

## Test Environment

- Mac mini, Apple M6
- macOS 27.2.1
- Apple Silicon (arm64)
- System Integrity Protection enabled

## Virtual Display and Resolution Tests

| Test | Observed result |
| --- | --- |
| Default launch | `Aspectra` virtual display at 1680×1050 HiDPI (3360×2100), 60 Hz, automatically main |
| 800×600 | HiDPI backing of 1600×1200 |
| 3440×1440 | HiDPI backing of 6880×2880 |
| 1200×1920 portrait | HiDPI backing of 2400×3840 |
| 3840×2160 | HiDPI backing of 7680×4320 |
| 3840×2400 | HiDPI backing of 7680×4800; macOS reports a 3840×2400 UI |
| 2160×3840 portrait | HiDPI backing of 4320×7680; macOS reports a 2160×3840 UI |
| 2880×2880 square | HiDPI backing of 5760×5760 |
| 3840×3840 | Rejected because it exceeds the configured pixel budget |
| 3000×600 (5:1) | Rejected because it exceeds the aspect-ratio limit |

The reported backing resolution is twice the logical resolution on each axis. For example, 3840×2160 HiDPI appears as 7680×4320 pixels in system diagnostics; this does not expose an 8K logical desktop mode.

## Lifecycle and Configuration Tests

- Switching modes does not recreate the virtual display.
- The virtual display can be made the macOS main display and is removed when the app quits.
- Custom mode `3000×1200` survived an app restart after the configuration-loading fix.
- Launching through `aspectra://set/...` while the app is stopped correctly creates the display and selects the requested mode.
- Invalid configuration roots and impossible limits fall back to a usable configuration instead of preventing startup.
- Install and uninstall scripts were tested with a per-user LaunchAgent.

Earlier tests used an HDMI dummy plug as a fallback display. Its presence is not a current requirement; after FileVault was disabled and automatic login was configured, the dummy plug was removed.

## Package and Static Checks

- `bash -n` passed for the shell scripts.
- `plutil -lint Info.plist` passed.
- `codesign --verify --deep --strict` passed for the ad-hoc signed app.
- DMG and ZIP SHA256 checksum files were generated and verified.
- DMG installation, URL scheme handling, and uninstall were exercised.

The app is ad-hoc signed. `spctl --assess` rejects it because it has no Developer ID signature or notarization. This is expected in the current development package and must be disclosed to users.

## Remote Desktop Validation

- One mainstream remote desktop client was manually validated with the virtual display as the main display.
- A normal cold reboot with FileVault disabled and automatic login enabled was completed successfully: the user session started, Aspectra recreated its virtual display, and remote desktop access was restored.
- Controlled power-loss recovery was also validated: after power was restored, the Mac started automatically, Aspectra recreated its virtual display, and remote desktop access returned.
- No claim is made that every remote desktop client or every display arrangement is compatible.
- Screen-capture permissions remain the responsibility of the remote desktop software.

## Localization and Menu Bar Tests

- A missing `language` setting defaults to `en`; the accessibility tree showed English menu labels.
- Selecting Simplified Chinese persists `zh-Hans`; after reloading, the menu showed Chinese labels including 自定义分辨率, 显示分辨率, and 语言.
- A missing `showResolution` setting defaults to `true`, showing the current logical resolution beside the icon.
- Disabling it leaves only the menu-bar icon; re-enabling restores the resolution text.
- Both settings persist in `config.json` and are restored on launch.

## Drag Installation and LaunchAgent Tests

- Both the final DMG and ZIP binaries report `minos 14.0`; the build and package scripts enforce the deployment target and verify the signature.
- Malformed plists with wrong labels and argument types were repaired without crashing. `Disabled`, `Program`, and `BundleProgram` conflicts were removed, unknown keys were dropped, and a safe `StandardOutPath` key was preserved.
- The uninstall helper refused to delete a directory at the plist path, preserving its marker file.
- Packaging aborted on an already-mounted same-named volume and left that volume mounted.
- Running from the source `build/` directory or directly from the mounted DMG did not create a LaunchAgent.
- Copying the app from the DMG to `~/Applications` and launching it created a valid LaunchAgent with the installed executable path and `RunAtLoad = true`.
- The first manual launch did not bootstrap a duplicate instance. A separate `launchctl bootstrap` check started exactly one process.
- The in-app uninstall confirmation moved the app to the Trash, removed the LaunchAgent, stopped the process, and retained `config.json`.
- Restoring the app and launching it again recreated the LaunchAgent successfully.
- The final DMG contains only `Aspectra.app` and an `Applications` alias as visible items, with a branded background and symmetric icon positions.

## Remaining Validation Before Relying on Deployment

1. Repeat the reboot test for each remote desktop client you intend to support.
2. Validate Apple Silicon MacBook clamshell behavior, including lid-close sleep/wake, whether external input devices or a physical display are required, cold reboot, and power restoration.
3. Validate older macOS versions and Intel Macs before claiming support for them.
4. Visually confirm the menu-bar icon and menu behavior on the target macOS version.

## Technical References

- `CGVirtualDisplay` behavior and the need to declare both 1x and 2x modes: [hidpify DESIGN](https://github.com/raeseoklee/hidpify/blob/main/DESIGN.md)
- Virtual-display physical size and online behavior: [opendisplay PR #480](https://github.com/peetzweg/opendisplay/pull/480)
- HiDPI backing explanation: [BetterDisplay documentation](https://betterdisplay.pro/guide/faq/scaling/hidpi-resolution-limits/)
- Display enumeration framework: [Apple ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit)
- Duplicate low-resolution mode enumeration: [Apple documentation](https://developer.apple.com/documentation/coregraphics/kcgdisplayshowduplicatelowresolutionmodes)
