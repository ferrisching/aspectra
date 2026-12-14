# Aspectra — HiDPI Virtual Displays for Headless Macs

[English](README.md) | [简体中文](README.zh-CN.md)

<p align="center"><img src="Resources/AppIcon-1024.png" width="140" alt="Aspectra icon"></p>

Aspectra is a macOS menu-bar utility that creates a virtual display with **custom aspect ratios and HiDPI (2x) rendering**. It gives remote desktop software a sharp, correctly proportioned display without relying on the limited modes of an HDMI dummy plug.

## Features

- Arbitrary aspect ratios from **1:2 to 3.6:1**, including 16:10, 16:9, 21:9, 32:9, portrait, and square layouts.
- HiDPI rendering for every mode exposed by the app.
- Logical resolutions from **800×600** up to the **4K-class envelope** (long side ≤3840, total pixels ≤3840×2400).
- Supports **3840×2160**, **3840×2400**, **2160×3840**, and **2880×2880**.
- Menu-bar mode switching, custom resolutions, presets, and `aspectra://` automation.
- Optional automatic main-display behavior and per-user login launch.

## Requirements and Compatibility

- **Target requirement: macOS 14 or later**. Only the configuration below has been validated; support across that entire range is not claimed.
- Validated on **Apple Silicon with macOS 27.2.1**. Intel Macs and older macOS versions have not been verified.
- Uses the private CoreGraphics `CGVirtualDisplay` API, so compatibility with future macOS releases is not guaranteed.
- The menu UI defaults to **English**, with **Simplified Chinese** available under **Language**. **Show Resolution** controls whether the current resolution appears next to the menu-bar icon and is enabled by default.
- One mainstream remote desktop client has been validated in the test environment. Compatibility with other clients and configurations may vary.

## Download and Install

Download **`Aspectra-1.0.0.dmg`** from the project’s **[GitHub Releases](https://github.com/ferrisching/aspectra/releases)** page.

1. Mount the DMG.
2. Run **`Install.command`**.
3. If Gatekeeper blocks it, right-click `Install.command` and choose **Open**.
4. After installation, the menu bar shows the Aspectra icon and current logical resolution.

The installer copies the app to `~/Applications/Aspectra.app` and installs the per-user LaunchAgent `com.cheng.Aspectra`. No administrator privileges are required.

To remove Aspectra, run **`Uninstall.command`** from the DMG. The virtual display disappears when the app quits.

> The app is currently **ad-hoc signed and not notarized**. Only open it if you trust the source. If you need the advanced quarantine workaround, see the troubleshooting notes in `INSTALL.txt`; right-clicking and choosing Open is preferred.

## Quick Start

1. Launch Aspectra. It creates the virtual display and, by default, makes it the macOS main display.
2. Open the menu-bar item and choose a resolution.
3. Use **Custom Resolution…** to enter another logical width × height, or **Add Common Resolution** to add a preset.
4. Connect with your remote desktop client. If necessary, select `Aspectra` in the client’s display list.

Switch modes from Terminal while the app is running:

```bash
open -g "aspectra://set/1920x1200"
open -g "aspectra://set/3440x1440"
open -g "aspectra://set/3840x2400"   # 4K 16:10
open -g "aspectra://set/2160x3840"   # 4K portrait
```

## Resolution Limits and Configuration

| Item | Default behavior |
| --- | --- |
| Minimum | 800×600; short side ≥600 and long side ≥800 |
| Maximum | Long side ≤3840 and total pixels ≤9,216,000 (3840×2400) |
| Aspect ratio | 1:2 to 3.6:1, configurable |
| Rendering | All exposed modes use 2x HiDPI; unavailable HiDPI modes are rejected |
| Default mode | 1680×1050 |

Configuration file: `~/Library/Application Support/Aspectra/config.json`.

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

Restart the app after editing `modes` or the limits. `maxPixels` controls the total logical pixel budget, while `maxWidth` and `maxHeight` limit each axis. `language` accepts `en` (default) or `zh-Hans`; `showResolution` defaults to `true` and controls the resolution text beside the menu-bar icon.

## Remote Desktop Notes

- Remote desktop software commonly uses ScreenCaptureKit and generally captures the **main display** first. Aspectra therefore makes its virtual display main by default.
- Keep displays in **extended** mode. Do not use macOS mirroring or “show only on one display.”
- The virtual display exists only in a logged-in user session. It is not available at the FileVault preboot screen.
- If your client supports disconnect locking or automatic unlock, configure those features according to your security requirements.

## Limitations and Security

- **Private API:** macOS upgrades can change or remove `CGVirtualDisplay` behavior. Revalidate after upgrading.
- **4K cost:** 4K HiDPI uses roughly 33–37 million backing pixels. For everyday remote use, 1680×1050 to 2560×1440 is usually more practical.
- **Display lifetime:** quitting Aspectra or logging out removes the virtual display and can move windows to another available display.
- **Avoid unnecessary recreation:** changing modes does not recreate the display, but explicit recreation and wake recovery can restart remote capture.
- **Headless reboot validation:** both a normal cold reboot and controlled power-loss recovery have been validated on the development Mac, including automatic startup, virtual-display creation, and remote-desktop reconnection. Other hardware and OS environments remain unverified.

For unattended reboots, power-loss recovery, FileVault, and automatic login, see the **optional advanced guide** below. Those settings are **not required for normal installation**.

## Build from Source

```bash
# From the repository root
./build.sh        # Build build/Aspectra.app and build/displayinfo
./install.sh      # Install to ~/Applications and enable per-user login launch
./uninstall.sh    # Remove the app and LaunchAgent
./package.sh      # Generate DMG, ZIP, and SHA256SUMS in dist/
```

For temporary use, run `open -g build/Aspectra.app` without installing the LaunchAgent.

## Advanced Guides and Project Documents

- **Optional headless configuration:** [English](docs/HEADLESS.md) · [简体中文](docs/HEADLESS.zh-CN.md)
- **Validation record and remaining checks:** [English](docs/TESTING.md) · [简体中文](docs/TESTING.zh-CN.md)
- **Maintainer release workflow (source repository):** `RELEASING.md`
- **Release notes:** [English](RELEASE_NOTES.md) · [简体中文](RELEASE_NOTES.zh-CN.md)

## Implementation Notes

Aspectra declares both a 1x and a 2x `CGVirtualDisplayMode` for every logical size, then sets `hiDPI = 1`. WindowServer derives the corresponding HiDPI mode. Mode changes use the public `CGConfigureDisplayWithDisplayMode` API without recreating the virtual display.

Core implementation: `Sources/VirtualDisplay.m` and `Sources/AppDelegate.m`.

## Project Layout

```
Sources/                 App and virtual-display implementation
Resources/               App icon, menu icon, and SVG sources
docs/                    Advanced guides and validation records
package/                 Installer, uninstaller, and install instructions
build.sh                 Build the app
package.sh               Build DMG/ZIP packages
release-gh.sh            Create GitHub Releases
RELEASING.md             Maintainer release checklist
README.md                Default English documentation
README.zh-CN.md          Simplified Chinese documentation
```

## License

MIT License, Copyright (c) 2026 ferrisching. See [LICENSE](LICENSE). The source-repository file `Resources/logo.svg` is provided under the same license.
