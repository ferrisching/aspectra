# Aspectra

<p align="center">
  <img src="docs/images/social-preview-zh-CN.png" width="1000" alt="Aspectra — 面向无头 Mac 的 HiDPI 虚拟屏">
</p>

<p align="center">
  <a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a>
</p>

<p align="center">
  <a href="https://github.com/ferrisching/aspectra/releases"><img src="https://img.shields.io/github/v/release/ferrisching/aspectra?display_name=tag" alt="最新版本"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-blue" alt="macOS 14 或更高版本">
  <img src="https://img.shields.io/badge/Apple%20Silicon-arm64-black" alt="Apple Silicon">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-green" alt="MIT 许可"></a>
</p>

无需 HDMI 欺骗器，为无头 Mac 创建清晰、比例正确的远程桌面。Aspectra 常驻菜单栏，可创建自定义分辨率、全部使用 **HiDPI（2x）渲染**的虚拟显示器。

## 下载

### [下载 Aspectra 1.0.1 macOS 版](https://github.com/ferrisching/aspectra/releases/download/v1.0.1/Aspectra-1.0.1.dmg)

[ZIP 安装包](https://github.com/ferrisching/aspectra/releases/download/v1.0.1/Aspectra-1.0.1.zip) · [SHA256 校验文件](https://github.com/ferrisching/aspectra/releases/download/v1.0.1/SHA256SUMS-1.0.1.txt) · [发布说明](https://github.com/ferrisching/aspectra/releases/tag/v1.0.1)

**系统要求：** macOS 14 或更高版本 · Apple Silicon · MIT 免费开源。<br>
**已验证配置：** Apple Silicon + macOS 27.2.1；其他 macOS 版本和 Intel Mac 尚未验证。

> **Gatekeeper 提示：** 当前版本为 ad-hoc 签名且未公证。将 Aspectra 拖入“应用程序”后，首次运行时请右键 `Aspectra.app` 并选择“打开”。请只安装来自可信来源的软件。

## 为什么选择 Aspectra？

| | Aspectra | HDMI 欺骗器 |
| --- | --- | --- |
| 额外硬件 | **不需要** | 需要购买并连接 |
| 分辨率和长宽比 | 自定义，支持 1:2 ～ 3.6:1 | 固定或取决于型号 |
| HiDPI | App 提供的所有档位均为 2x | 取决于欺骗器和显卡 |
| 竖屏和超宽屏 | 内置支持 | 取决于欺骗器 |
| 成本 | **MIT 免费开源** | 需要购买硬件 |

## 功能特性

- **自定义 HiDPI 虚拟屏：** 逻辑分辨率从 800×600 到 4K 级范围。
- **灵活布局：** 16:10、16:9、21:9、32:9、竖屏和方形。
- **4K 级预设：** 3840×2160、3840×2400、2160×3840、2880×2880。
- **菜单栏控制：** 切换档位、添加自定义分辨率，也可隐藏分辨率文字。
- **自动化：** 支持 `aspectra://` URL 命令和用户级登录自启。
- **中英文界面：** 默认英文，可在 **Language / 语言** 中切换为简体中文。

## 安装与使用

<p><img src="docs/images/install-window.png" width="720" alt="Aspectra 拖拽到“应用程序”的安装窗口"></p>

1. 下载并打开 DMG。
2. 将 **Aspectra** 拖到 **Applications（应用程序）**，然后推出 DMG。
3. 从“应用程序”打开 `Aspectra.app`；如果 Gatekeeper 拦截，右键并选择“打开”。
4. 首次从 `/Applications` 或 `~/Applications` 启动时，Aspectra 会自己创建 LaunchAgent。直接从 DMG 或源码目录运行不会创建。
5. 点击 Aspectra 菜单栏图标选择分辨率，再使用远程桌面客户端连接。

卸载时在 App 菜单中选择 **Uninstall Aspectra… / 卸载 Aspectra…**。这会移除 LaunchAgent 并将 App 移入废纸篓，用户配置保留。ZIP 高级安装包也提供 `Uninstall.command`。

App 运行时也可通过终端切档：

```bash
open -g "aspectra://set/1920x1200"
open -g "aspectra://set/3440x1440"
open -g "aspectra://set/3840x2400"   # 4K 16:10
open -g "aspectra://set/2160x3840"   # 4K 竖屏
```

## 兼容性与验证

- **目标系统要求：** macOS 14 或更高版本。目前仅在 Apple Silicon（**macOS 27.2.1**）完成验证；Intel Mac 和更早的 macOS 版本尚未验证。
- **远程桌面：** 已使用一种主流远程桌面客户端完成验证，其他客户端和显示器配置可能表现不同。
- **无头恢复：** 开发机已验证正常冷重启和受控断电恢复，均可自动启动并恢复远程连接。
- **私有 API：** 使用 CoreGraphics `CGVirtualDisplay`，未来 macOS 版本可能需要适配。

## MacBook 合盖使用（实验性）

可以在 Apple Silicon MacBook 上评估合盖远程使用场景，但 **MacBook 硬件及合盖使用尚未经过实机验证**。

Aspectra 不会阻止系统睡眠，也不能改变合盖后的系统行为。macOS 可能要求连接电源和外接输入设备，某些机型可能还需要物理显示器才能保持唤醒。

依赖合盖远程使用前，请完成以下检查：

1. 连接电源并确保散热良好。
2. 确认远程桌面服务会随登录启动，睡眠设置不会中断远程访问。不要为了使用 Aspectra 而全局关闭睡眠。
3. 远程采集时保持 `autoMain = true`；如果本地使用需要以内置屏为主屏，则设为 `false`。
4. 分别测试合盖后的连接、开盖后的恢复、冷重启和断电恢复。

不要为了合盖使用而修改 FileVault 或自动登录。只有确实需要无人值守启动时，才参考下方可选无头指南进行配置。
### 验证是否进入睡眠及远程连接能否恢复

远程连接失败本身**不能**证明 Mac 已进入睡眠。请从另一台设备发起重连，并在重新开盖后检查睡眠和唤醒记录。

1. 合盖前，确认远程桌面连接正常，并确认 Aspectra 正在运行。
2. 合盖约 2 分钟后尝试重连；再等待约 15 分钟重试，以覆盖延迟进入睡眠的情况。
3. 重新开盖后，检查相关记录：

```bash
pmset -g log | grep -E "Sleep|Wake|Lid" | tail -30
pgrep -x Aspectra
launchctl print "gui/$(id -u)/com.cheng.Aspectra"
```

4. 如果合盖时间附近出现 `Sleep` 记录，说明存在睡眠/唤醒行为；如果没有，应优先排查网络和远程桌面服务。恢复连接后，还要确认分辨率、主屏状态和远程采集是否正常。
5. 如果需要无人值守使用，请把冷重启和断电恢复作为独立验收项目，不要只做合盖测试。

### 欢迎反馈实机验证结果

如果你已在 MacBook 上验证通过，或遇到合盖使用问题，欢迎[提交 GitHub Issue](https://github.com/ferrisching/aspectra/issues/new)。请附上 MacBook 型号和芯片、macOS 版本、远程桌面客户端、电源与外接设备情况、睡眠设置、合盖时长以及验证结果。相关的 `pmset -g log` 记录会特别有帮助。请注意隐藏个人信息、密码和设备标识。
日常远程使用建议优先选择 **1680×1050 ～ 2560×1440**；4K HiDPI 约需 3300 万～3700 万个 backing 像素，开销更高。

## 配置

| 项目 | 默认行为 |
| --- | --- |
| 最小值 | 800×600；短边 ≥600、长边 ≥800 |
| 最大值 | 最长边 ≤3840，总像素 ≤9,216,000 |
| 长宽比 | 1:2 ～ 3.6:1，可配置 |
| 渲染方式 | 所有对外档位均为 2x HiDPI |
| 默认档位 | 1680×1050 |

配置文件：`~/Library/Application Support/Aspectra/config.json`。

<details>
<summary>查看配置示例和高级设置</summary>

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

修改 `modes` 或限制后请重启 App。`language` 支持 `en` 和 `zh-Hans`；`showResolution` 控制是否在菜单栏图标后显示分辨率。

</details>

## 远程桌面使用说明

- Aspectra 默认将虚拟屏设为 macOS 主显示器，因为许多远程桌面客户端会优先抓取主屏。
- 请保持“扩展这些显示器”，不要使用镜像模式。
- 虚拟屏只存在于已登录的用户会话中，FileVault 预启动界面不可用。
- 退出 Aspectra 或注销会移除虚拟屏，正常切档不会重建虚拟屏。
- FileVault、自动登录和断电恢复属于**可选高级配置**，并非正常安装的必要步骤。

## 从源码构建

```bash
git clone https://github.com/ferrisching/aspectra.git
cd aspectra

./build.sh        # 生成 build/Aspectra.app 和 build/displayinfo
./install.sh      # 安装到 ~/Applications 并启用登录自启
./uninstall.sh    # 移除 App 和 LaunchAgent
./package.sh      # 在 dist/ 生成 DMG、ZIP 和 SHA256SUMS
```

只想临时使用时，可运行 `open -g build/Aspectra.app`，无需安装 LaunchAgent。

## 文档

- **可选无头配置**：[English](docs/HEADLESS.md) · [简体中文](docs/HEADLESS.zh-CN.md)
- **验证记录**：[English](docs/TESTING.md) · [简体中文](docs/TESTING.zh-CN.md)
- **发布说明**：[English](RELEASE_NOTES.md) · [简体中文](RELEASE_NOTES.zh-CN.md)
- **维护者发布流程（源码仓库）**：`RELEASING.md`

<details>
<summary>实现说明</summary>

Aspectra 为每个逻辑尺寸同时声明 1x 和 2x 的 `CGVirtualDisplayMode`，再设置 `hiDPI = 1`，由 WindowServer 派生对应的 HiDPI 模式。切档使用公开的 `CGConfigureDisplayWithDisplayMode` API，不需要重建虚拟屏。

核心实现：`Sources/VirtualDisplay.m` 和 `Sources/AppDelegate.m`。

</details>

## License

MIT License，Copyright (c) 2026 ferrisching。见 [LICENSE](LICENSE)。
