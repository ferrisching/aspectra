# Aspectra — 面向无头 Mac 的 HiDPI 虚拟屏

[English](README.md) | [简体中文](README.zh-CN.md)

<p align="center"><img src="Resources/AppIcon-1024.png" width="140" alt="Aspectra 图标"></p>

Aspectra 是一款 macOS 菜单栏工具，可创建**自定义长宽比、全部 HiDPI（2x）渲染**的虚拟显示器，为远程桌面软件提供清晰、比例正确的画面，不再受 HDMI 欺骗器有限 EDID 档位的限制。

## 功能特性

- 支持 **1:2 ～ 3.6:1** 的任意长宽比，包括 16:10、16:9、21:9、32:9、竖屏和方形布局。
- App 提供的所有档位均使用 HiDPI 渲染。
- 逻辑分辨率从 **800×600** 到 **4K 级范围**（最长边 ≤3840，总像素 ≤3840×2400）。
- 支持 **3840×2160**、**3840×2400**、**2160×3840** 和 **2880×2880**。
- 菜单栏切档、自定义分辨率、常用预设和 `aspectra://` 自动化。
- 可自动设为主显示器，并支持用户级登录自启。

## 系统要求与兼容性

- **目标系统要求：macOS 14 或更高版本**。目前仅验证了下述配置，不表示已经支持整个版本范围。
- 仅在 **Apple Silicon + macOS 27.2.1** 上完成文中所列验证；Intel Mac 和更早的 macOS 版本尚未验证。
- 使用 CoreGraphics 私有 `CGVirtualDisplay` API，无法保证与未来 macOS 版本兼容。
- 菜单界面默认使用**英文**，可在 **Language / 语言** 中切换为**简体中文**；菜单栏默认显示当前分辨率，可通过“显示分辨率 / Show Resolution”隐藏后仅保留图标。
- 已在测试环境中使用一种主流远程桌面客户端完成验证；其他客户端和配置的兼容性可能不同。

## 下载与安装

从项目的 **[GitHub Releases](https://github.com/ferrisching/aspectra/releases)** 页面下载 **`Aspectra-1.0.0.dmg`**。

1. 挂载 DMG。
2. 运行 **`Install.command`**。
3. 如果 Gatekeeper 拦截，右键 `Install.command` 并选择**打开**。
4. 安装完成后，菜单栏会显示 Aspectra 图标和当前逻辑分辨率。

安装器会将 App 复制到 `~/Applications/Aspectra.app`，并安装用户级 LaunchAgent `com.cheng.Aspectra`，不需要管理员权限。

如需卸载，运行 DMG 中的 **`Uninstall.command`**。退出 App 后虚拟屏会消失。

> 当前 App 为 **ad-hoc 签名，未做 Developer ID 公证**。请仅在信任来源的情况下打开。高级隔离属性处理方法见 `INSTALL.txt`；优先使用右键“打开”。

## 快速开始

1. 启动 Aspectra，默认会创建虚拟屏并将其设为 macOS 主显示器。
2. 点击菜单栏图标，选择需要的分辨率。
3. 通过“自定义分辨率…”输入其他逻辑宽×高，或通过“添加常用分辨率”添加预设。
4. 使用远程桌面客户端连接；如有需要，在客户端的屏幕列表中选择 `Aspectra`。

App 运行时也可通过终端切档：

```bash
open -g "aspectra://set/1920x1200"
open -g "aspectra://set/3440x1440"
open -g "aspectra://set/3840x2400"   # 4K 16:10
open -g "aspectra://set/2160x3840"   # 4K 竖屏
```

## 分辨率限制与配置

| 项目 | 默认行为 |
| --- | --- |
| 最小值 | 800×600；短边 ≥600、长边 ≥800 |
| 最大值 | 最长边 ≤3840，总像素 ≤9,216,000（3840×2400） |
| 长宽比 | 1:2 ～ 3.6:1，可配置 |
| 渲染方式 | 所有对外档位均为 2x HiDPI；无法提供 HiDPI 的模式会被拒绝 |
| 默认档位 | 1680×1050 |

配置文件：`~/Library/Application Support/Aspectra/config.json`。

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

修改 `modes` 或限制后请重启 App。`maxPixels` 控制逻辑总像素预算，`maxWidth` 和 `maxHeight` 分别限制两个轴。`language` 支持 `en`（默认）和 `zh-Hans`；`showResolution` 默认为 `true`，控制是否在菜单栏图标后显示分辨率。

## 远程桌面使用说明

- 远程桌面软件通常通过 ScreenCaptureKit 枚举显示器，并优先抓取**主显示器**，因此 Aspectra 默认将虚拟屏设为主屏。
- 请保持“扩展这些显示器”，不要使用 macOS 的“镜像”或“仅在 1 上显示”。
- 虚拟屏只存在于已登录的用户会话中，FileVault 预启动界面不可用。
- 如果客户端支持断开锁屏或自动解锁，请按自己的安全要求配置。

## 限制与安全说明

- **私有 API**：macOS 升级可能改变或移除 `CGVirtualDisplay` 行为，升级后需重新验证。
- **4K 开销**：4K HiDPI 约需 3300 万～3700 万个 backing 像素。日常远控建议使用 1680×1050 ～ 2560×1440。
- **显示生命周期**：退出 Aspectra 或注销会移除虚拟屏，窗口可能转移到其他可用显示器。
- **避免不必要地重建**：正常切档不重建虚拟屏，但手动重建和唤醒恢复可能使远程采集重新开始。
- **无头重启验收**：开发机已验证正常冷重启和受控断电恢复，均可自动启动、创建虚拟屏并恢复远程连接；其他硬件和系统环境仍未验证。

无人值守重启、断电恢复、FileVault 和自动登录属于**可选高级配置**，并非正常安装 Aspectra 的必要步骤，详见下方高级指南。

## 从源码构建

```bash
# 在仓库根目录
./build.sh        # 生成 build/Aspectra.app 和 build/displayinfo
./install.sh      # 安装到 ~/Applications 并启用用户级登录自启
./uninstall.sh    # 移除 App 和 LaunchAgent
./package.sh      # 在 dist/ 生成 DMG、ZIP 和 SHA256SUMS
```

只想临时使用时，可运行 `open -g build/Aspectra.app`，无需安装 LaunchAgent。

## 高级指南与项目文档

- **可选无头配置**：[English](docs/HEADLESS.md) · [简体中文](docs/HEADLESS.zh-CN.md)
- **验证记录与待验收项目**：[English](docs/TESTING.md) · [简体中文](docs/TESTING.zh-CN.md)
- **维护者发布流程（源码仓库）**：`RELEASING.md`
- **发布说明**：[English](RELEASE_NOTES.md) · [简体中文](RELEASE_NOTES.zh-CN.md)

## 实现说明

Aspectra 为每个逻辑尺寸同时声明 1x 和 2x 的 `CGVirtualDisplayMode`，再设置 `hiDPI = 1`，由 WindowServer 派生对应的 HiDPI 模式。切档使用公开的 `CGConfigureDisplayWithDisplayMode` API，不需要重建虚拟屏。

核心实现：`Sources/VirtualDisplay.m` 和 `Sources/AppDelegate.m`。

## 项目结构

```
Sources/                 App 与虚拟屏实现
Resources/               App 图标、菜单栏图标和 SVG 源稿
docs/                    高级指南与验证记录
package/                 安装器、卸载器和安装说明
build.sh                 构建 App
package.sh               生成 DMG/ZIP 安装包
release-gh.sh            创建 GitHub Releases
RELEASING.md             维护者发布检查清单
README.md                默认英文文档
README.zh-CN.md          简体中文文档
```

## License

MIT License，Copyright (c) 2026 ferrisching。见 [LICENSE](LICENSE)。源码仓库中的 `Resources/logo.svg` 同样以 MIT 许可提供。
