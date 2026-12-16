# Aspectra

<p align="center">
  <img src="docs/images/social-preview.png" width="1000" alt="Aspectra — HiDPI virtual displays for headless Macs">
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://github.com/ferrisching/aspectra/releases"><img src="https://img.shields.io/github/v/release/ferrisching/aspectra?display_name=tag" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-blue" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/Apple%20Silicon-arm64-black" alt="Apple Silicon">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT license"></a>
</p>

Create a sharp, correctly proportioned remote desktop on a headless Mac — **without an HDMI dummy plug**. Aspectra lives in the menu bar and creates custom virtual displays with **HiDPI (2x) rendering**.

## Download

### [Download Aspectra 1.0.1 for macOS](https://github.com/ferrisching/aspectra/releases/download/v1.0.1/Aspectra-1.0.1.dmg)

[ZIP package](https://github.com/ferrisching/aspectra/releases/download/v1.0.1/Aspectra-1.0.1.zip) · [SHA256 checksums](https://github.com/ferrisching/aspectra/releases/download/v1.0.1/SHA256SUMS-1.0.1.txt) · [Release notes](https://github.com/ferrisching/aspectra/releases/tag/v1.0.1)

**Requirements:** macOS 14 or later · Apple Silicon · Free and open source under MIT.<br>
**Validated configuration:** macOS 27.2.1 on Apple Silicon; other macOS versions and Intel Macs have not been verified.

> **Gatekeeper note:** the current release is ad-hoc signed and not notarized. After dragging Aspectra to Applications, right-click `Aspectra.app` and choose **Open** on first launch. Only install software from sources you trust.

## Why Aspectra?

| | Aspectra | HDMI dummy plug |
| --- | --- | --- |
| Extra hardware | **None** | Required |
| Resolution and aspect ratio | Custom, from 1:2 to 3.6:1 | Fixed or model-dependent |
| HiDPI | 2x for every mode exposed by the app | Depends on the plug and GPU |
| Portrait and ultrawide layouts | Built in | Depends on the plug |
| Cost | **Free, MIT-licensed** | Hardware purchase |

## Features

- **Custom HiDPI displays:** logical resolutions from 800×600 up to a 4K-class envelope.
- **Flexible layouts:** 16:10, 16:9, 21:9, 32:9, portrait, and square.
- **4K-class presets:** 3840×2160, 3840×2400, 2160×3840, and 2880×2880.
- **Menu-bar control:** switch modes, add custom resolutions, or hide the resolution label.
- **Automation:** `aspectra://` URL commands and per-user login launch.
- **English and Chinese UI:** English by default, Simplified Chinese under **Language**.

## Install and Start

<p><img src="docs/images/install-window.png" width="720" alt="Aspectra drag-to-Applications installation window"></p>

1. Download and open the DMG.
2. Drag **Aspectra** to **Applications**, then eject the DMG.
3. Open `Aspectra.app` from Applications. If Gatekeeper blocks it, right-click and choose **Open**.
4. On first launch from `/Applications` or `~/Applications`, Aspectra creates its own LaunchAgent. Running from the DMG or a source folder does not create one.
5. Open the Aspectra menu-bar item and choose a resolution, then connect with your remote desktop client.

To uninstall, choose **Uninstall Aspectra…** in the app menu. This removes the LaunchAgent and moves the app to the Trash while retaining your configuration. The ZIP package also includes `Uninstall.command` for script-based installation.

Switch resolutions from Terminal while the app is running:

```bash
open -g "aspectra://set/1920x1200"
open -g "aspectra://set/3440x1440"
open -g "aspectra://set/3840x2400"   # 4K 16:10
open -g "aspectra://set/2160x3840"   # 4K portrait
```

## Compatibility and Validation

- **Target requirement:** macOS 14 or later. Only Apple Silicon with **macOS 27.2.1** has been validated; Intel Macs and older macOS versions have not been verified.
- **Remote desktop:** one mainstream remote desktop client has been validated. Other clients and display arrangements may behave differently.
- **Headless recovery:** both a normal cold reboot and controlled power-loss recovery have been validated on the development Mac, including automatic startup and remote-desktop reconnection.
- **Private API:** Aspectra uses CoreGraphics `CGVirtualDisplay`; future macOS releases may require changes.

## MacBook Clamshell Use (Experimental)

Aspectra can be evaluated on Apple Silicon MacBooks used with the lid closed, but **MacBook hardware and clamshell operation have not been validated**.

Aspectra does not prevent sleep or override lid-close behavior. macOS may require a power adapter and external input devices, and some models may require a physical display to remain awake.

Before relying on clamshell use:

1. Connect power and ensure adequate ventilation.
2. Confirm that the remote desktop service starts at login and that sleep settings do not interrupt remote access. Do not disable sleep globally just to use Aspectra.
3. Keep `autoMain = true` for remote capture, or set it to `false` if the built-in display should remain primary for local use.
4. Test connection after closing the lid, recovery after reopening it, a cold reboot, and power restoration.

Do not change FileVault or automatic-login settings just for clamshell use. Configure unattended startup only when that behavior is actually required, using the optional headless guide below.
### Verify Sleep and Remote Recovery

A failed remote connection alone does **not** prove that the Mac entered sleep. Test from another device, then inspect sleep/wake records after reopening the lid.

1. Before closing the lid, confirm that the remote desktop connection works and that Aspectra is running.
2. Close the lid for about 2 minutes and reconnect. Wait another 15 minutes and retry to catch delayed sleep.
3. After reopening the lid, inspect the records:

```bash
pmset -g log | grep -E "Sleep|Wake|Lid" | tail -30
pgrep -x Aspectra
launchctl print "gui/$(id -u)/com.cheng.Aspectra"
```

4. `Sleep` entries around the lid-close time indicate sleep/wake behavior. If there are no such entries, investigate the network and remote desktop service instead. Confirm the resolution, main-display state, and remote capture after reconnecting.
5. If unattended use is required, test a cold reboot and power restoration separately from the lid-close test.

### Share Your Results

If clamshell use works on your MacBook, or if you encounter a problem, please [open a GitHub issue](https://github.com/ferrisching/aspectra/issues/new). Include your MacBook model and chip, macOS version, remote desktop client, power and external-device setup, sleep settings, lid-close duration, and the result. Relevant `pmset -g log` lines are especially useful. Redact personal information, passwords, and device identifiers.
For everyday remote use, **1680×1050 to 2560×1440** is usually more practical than 4K HiDPI, which can require roughly 33–37 million backing pixels.

## Configuration

| Item | Default behavior |
| --- | --- |
| Minimum | 800×600; short side ≥600 and long side ≥800 |
| Maximum | Long side ≤3840 and total pixels ≤9,216,000 |
| Aspect ratio | 1:2 to 3.6:1, configurable |
| Rendering | All exposed modes use 2x HiDPI |
| Default mode | 1680×1050 |

Configuration file: `~/Library/Application Support/Aspectra/config.json`.

<details>
<summary>View configuration example and advanced settings</summary>

```json
{
  "modes": ["800x600", "1680x1050", "1920x1200", "1920x1080",
             "3440x1440", "3840x1080", "1200x1920", "3840x2160",
             "3840x2400", "2160x3840"],
  "default": "1680x1050",
  "autoMain": true,
  "language": "en",
  "showResolution": true,
  "minShortSide": 600,
  "minLongSide": 800,
  "minAspect": 0.5,
  "maxAspect": 3.6,
  "maxWidth": 3840,
  "maxHeight": 3840,
  "maxPixels": 9216000
}
```

Restart the app after editing `modes` or the limits. `language` accepts `en` or `zh-Hans`; `showResolution` controls the resolution text beside the menu-bar icon.

</details>

## Remote Desktop Notes

- Aspectra makes its virtual display the macOS main display by default because many remote desktop clients capture the main display first.
- Keep displays in **extended** mode, not mirroring.
- The virtual display exists only in a logged-in user session; it is unavailable at the FileVault preboot screen.
- Quitting Aspectra or logging out removes the virtual display. Normal mode switching does not recreate it.
- Optional FileVault, automatic-login, and power-recovery settings are **not required for normal installation**.

## Build from Source

```bash
git clone https://github.com/ferrisching/aspectra.git
cd aspectra

./build.sh        # Build build/Aspectra.app and build/displayinfo
./install.sh      # Install to ~/Applications and enable login launch
./uninstall.sh    # Remove the app and LaunchAgent
./package.sh      # Generate DMG, ZIP, and SHA256SUMS in dist/
```

For temporary use without installing a LaunchAgent, run `open -g build/Aspectra.app`.

## Documentation

- **Optional headless configuration:** [English](docs/HEADLESS.md) · [简体中文](docs/HEADLESS.zh-CN.md)
- **Validation record:** [English](docs/TESTING.md) · [简体中文](docs/TESTING.zh-CN.md)
- **Release notes:** [English](RELEASE_NOTES.md) · [简体中文](RELEASE_NOTES.zh-CN.md)
- **Maintainer release workflow (source repository):** `RELEASING.md`

<details>
<summary>Implementation notes</summary>

Aspectra declares both a 1x and a 2x `CGVirtualDisplayMode` for every logical size, then sets `hiDPI = 1`. WindowServer derives the corresponding HiDPI mode. Mode changes use the public `CGConfigureDisplayWithDisplayMode` API without recreating the virtual display.

Core implementation: `Sources/VirtualDisplay.m` and `Sources/AppDelegate.m`.

</details>

## License

MIT License, Copyright (c) 2026 ferrisching. See [LICENSE](LICENSE).
