# Aspectra 1.0.1

[English](RELEASE_NOTES.md) | [简体中文](RELEASE_NOTES.zh-CN.md)

Aspectra is a macOS menu-bar utility that creates custom-aspect-ratio HiDPI (2x) virtual displays for headless Macs and remote desktop software.

## Highlights

- Standard drag-to-Applications DMG with a clean branded installation window.
- First launch from `/Applications` or `~/Applications` automatically creates the per-user LaunchAgent.
- Running from the DMG or a source folder does not create a LaunchAgent.
- New **Uninstall Aspectra…** menu action removes the LaunchAgent and moves the app to the Trash while retaining configuration.
- English menu UI by default, optional Simplified Chinese, and configurable resolution text in the menu bar.
- Custom HiDPI modes from 800×600 to the 4K-class envelope, including portrait and ultrawide layouts.

## Install

1. Download and open `Aspectra-1.0.1.dmg`.
2. Drag **Aspectra** to **Applications**, then eject the DMG.
3. Open `Aspectra.app` from Applications. If Gatekeeper blocks it, right-click and choose **Open**.
4. On first launch, Aspectra creates its LaunchAgent automatically.

For scripted installation, use the ZIP package and run `Install.command`. To uninstall, use the app’s **Uninstall Aspectra…** menu action or the ZIP’s `Uninstall.command`.

## Requirements

- Target requirement: macOS 14 or later. Only Apple Silicon with macOS 27.2.1 has been validated; Intel Macs and older macOS versions have not been verified.
- Uses the private CoreGraphics `CGVirtualDisplay` API and is not distributed through the Mac App Store.
- The menu UI defaults to English, with Simplified Chinese available under Language.

## Known Limitations

- The app is ad-hoc signed and not notarized. Gatekeeper may block the first launch. Only open software from sources you trust.
- 4K HiDPI can require roughly 33–37 million backing pixels; 1680×1050 to 2560×1440 is more practical for everyday remote use.
- Future macOS releases may require changes because of the private API.
- Quitting Aspectra or logging out removes the virtual display.
- Normal cold reboot and controlled power-loss recovery have been validated on the development Mac. Other hardware, OS versions, and remote desktop clients remain unverified.

## Checksums

To verify only the DMG you downloaded:

```bash
grep 'Aspectra-1.0.1.dmg$' SHA256SUMS-1.0.1.txt | shasum -a 256 -c -
```
