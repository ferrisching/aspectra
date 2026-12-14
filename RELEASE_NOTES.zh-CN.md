# Aspectra 1.0.1

[English](RELEASE_NOTES.md) | [简体中文](RELEASE_NOTES.zh-CN.md)

Aspectra 是一款 macOS 菜单栏工具，可创建自定义长宽比、全部 HiDPI（2x）的虚拟显示器，供无头 Mac 和远程桌面软件使用。

## 本次更新

- 改为标准拖拽到“应用程序”的 DMG，提供简洁的品牌安装窗口。
- 首次从 `/Applications` 或 `~/Applications` 启动时，自动创建用户级 LaunchAgent。
- 直接从 DMG 或源码目录运行不会创建 LaunchAgent。
- 新增“卸载 Aspectra… / Uninstall Aspectra…”菜单项，移除 LaunchAgent 并将 App 移入废纸篓，用户配置保留。
- 菜单默认英文，可切换简体中文；菜单栏分辨率文字可配置显示或隐藏。
- 支持 800×600 到 4K 级自定义 HiDPI 档位，包括竖屏和超宽屏布局。

## 安装

1. 下载并打开 `Aspectra-1.0.1.dmg`。
2. 将 **Aspectra** 拖到 **Applications（应用程序）**，然后推出 DMG。
3. 从“应用程序”打开 `Aspectra.app`；如果 Gatekeeper 拦截，右键并选择“打开”。
4. 首次启动时，Aspectra 会自动创建 LaunchAgent。

需要脚本化安装时，使用 ZIP 包并运行 `Install.command`。卸载时可使用 App 菜单中的“卸载 Aspectra…”，或 ZIP 包中的 `Uninstall.command`。

## 系统要求

- 目标系统要求为 macOS 14 或更高版本。目前仅在 Apple Silicon（macOS 27.2.1）完成验证；Intel 和更早的 macOS 尚未验证。
- 使用 CoreGraphics 私有 API `CGVirtualDisplay`，不通过 Mac App Store 分发。
- 菜单默认英文，可在 Language / 语言 中切换为简体中文。

## 已知限制

- App 为 ad-hoc 签名，未做 Developer ID 签名或公证，首次打开可能被 Gatekeeper 拦截。请只在信任来源时打开。
- 4K HiDPI 约需 3300 万～3700 万个 backing 像素，日常远控建议使用 1680×1050 ～ 2560×1440。
- 依赖私有 API，未来 macOS 版本可能需要适配。
- 退出 Aspectra 或注销会移除虚拟屏。
- 开发机已验证正常冷重启和受控断电恢复；其他硬件、系统版本和远程桌面客户端仍未验证。

## 校验

只校验已下载的 DMG：

```bash
grep 'Aspectra-1.0.1.dmg$' SHA256SUMS-1.0.1.txt | shasum -a 256 -c -
```
