# 验证记录

[English](TESTING.md) | [简体中文](TESTING.zh-CN.md)

本文记录开发过程中完成的验证，不构成对其他 Mac、操作系统或远程桌面客户端的兼容性保证。

## 测试环境

- Mac mini，Apple M6
- macOS 27.2.1
- Apple Silicon（arm64）
- 系统完整性保护（SIP）开启

## 虚拟屏与分辨率测试

| 测试 | 观察结果 |
| --- | --- |
| 默认启动 | `Aspectra` 虚拟屏 1680×1050 HiDPI（3360×2100）@60Hz，自动成为主屏 |
| 800×600 | HiDPI backing 为 1600×1200 |
| 3440×1440 | HiDPI backing 为 6880×2880 |
| 1200×1920 竖屏 | HiDPI backing 为 2400×3840 |
| 3840×2160 | HiDPI backing 为 7680×4320 |
| 3840×2400 | HiDPI backing 为 7680×4800；macOS 显示 UI 为 3840×2400 |
| 2160×3840 竖屏 | HiDPI backing 为 4320×7680；macOS 显示 UI 为 2160×3840 |
| 2880×2880 方形 | HiDPI backing 为 5760×5760 |
| 3840×3840 | 超过配置的像素预算，被拒绝 |
| 3000×600（5:1） | 超过长宽比限制，被拒绝 |

诊断信息中的 backing 分辨率在每个轴上都是逻辑分辨率的 2 倍。例如，3840×2160 HiDPI 会显示为 7680×4320 像素，但这不表示开放了 8K 逻辑桌面档位。

## 生命周期与配置测试

- 正常切档不会重建虚拟屏。
- 虚拟屏可以设为 macOS 主显示器，退出 App 时会被移除。
- 修复配置加载顺序后，自定义档位 `3000×1200` 可以在 App 重启后保留。
- App 未运行时，通过 `aspectra://set/...` 冷启动可正确创建虚拟屏并选择请求的档位。
- 配置根节点无效或限制互相矛盾时，会恢复为可用配置，不会阻止启动。
- 安装和卸载脚本已使用用户级 LaunchAgent 验证。

早期测试使用 HDMI 欺骗器作为后备显示，但它不是当前的必需条件。关闭 FileVault 并配置自动登录后，欺骗器已经移除。

## 安装包与静态检查

- Shell 脚本均通过 `bash -n`。
- `plutil -lint Info.plist` 通过。
- ad-hoc 签名的 App 通过 `codesign --verify --deep --strict`。
- DMG 和 ZIP 的 SHA256 校验文件已生成并验证。
- 已验证 DMG 安装、URL scheme 处理和卸载。

App 当前为 ad-hoc 签名。由于没有 Developer ID 签名和公证，`spctl --assess` 会拒绝它。这是当前开发包的预期状态，发布时必须向用户说明。

## 远程桌面验证

- 已使用一种主流远程桌面客户端，在虚拟屏作为主屏的情况下完成手动验证。
- 已在 FileVault 关闭、自动登录开启的情况下完成正常冷重启：系统自动进入用户会话，Aspectra 自动创建虚拟屏，远程桌面连接恢复。
- 受控断电恢复也已验证：恢复供电后 Mac 自动启动，Aspectra 自动创建虚拟屏，远程桌面连接恢复。
- 不据此声称所有远程桌面客户端或所有显示器排列方式都兼容。
- 屏幕采集权限仍由远程桌面软件自身负责。

## 界面语言与菜单栏显示测试

- 配置中缺少 `language` 时默认使用 `en`，accessibility 树中已确认显示英文菜单。
- 选择简体中文后会保存 `zh-Hans`；重新加载后，菜单正确显示“自定义分辨率”“显示分辨率”“语言”等中文条目。
- 配置中缺少 `showResolution` 时默认为 `true`，菜单栏图标后显示当前逻辑分辨率。
- 关闭该选项后只保留菜单栏图标，重新开启后恢复分辨率文字。
- 两项设置都会写入 `config.json`，并在启动时恢复。

## 拖拽安装与 LaunchAgent 测试

- 最终 DMG 和 ZIP 中的二进制均显示 `minos 14.0`；构建和打包脚本会强制检查 deployment target 与签名。
- 对包含错误 Label 和参数类型的损坏 plist，App 能无崩溃地修复；会移除 `Disabled`、`Program`、`BundleProgram` 冲突及未知键，只保留安全的 `StandardOutPath` 可选项。
- 卸载辅助逻辑拒绝删除 plist 路径上的目录，目录中的标记文件得到保留。
- 遇到已挂载的同名卷宗时，打包会中止并保留原卷宗。
- 从源码 `build/` 目录或直接运行 DMG 中的 App 均不会创建 LaunchAgent。
- 将 DMG 中的 App 复制到 `~/Applications` 并启动后，创建了有效的 LaunchAgent，包含实际安装路径且 `RunAtLoad = true`。
- 首次手动启动不会通过 bootstrap 产生重复实例；另行执行 `launchctl bootstrap` 验证时只启动了一个进程。
- App 内卸载确认流程会将 App 移入废纸篓、移除 LaunchAgent、停止进程，并保留 `config.json`。
- 恢复 App 后再次启动能够重新创建 LaunchAgent。
- 最终 DMG 可见项目只有 `Aspectra.app` 和 `Applications` 别名，包含品牌背景，左右图标位置对称。

## 部署前仍需完成的验证

1. 对计划支持的每种远程桌面客户端分别做重启连接测试。
2. 在 Apple Silicon MacBook 上验证合盖行为，包括合盖睡眠/唤醒、是否需要外接输入设备或物理显示器、冷重启和断电恢复。
3. 在声称支持更早 macOS 版本或 Intel Mac 前完成对应验证。
4. 在目标 macOS 版本上目视确认菜单栏图标和菜单行为。

## 技术参考

- `CGVirtualDisplay` 行为及同时声明 1x/2x mode 的要求：[hidpify DESIGN](https://github.com/raeseoklee/hidpify/blob/main/DESIGN.md)
- 虚拟屏物理尺寸与上线行为：[opendisplay PR #480](https://github.com/peetzweg/opendisplay/pull/480)
- HiDPI backing 说明：[BetterDisplay 文档](https://betterdisplay.pro/guide/faq/scaling/hidpi-resolution-limits/)
- 显示器枚举框架：[Apple ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit)
- 重复低分辨率 mode 枚举：[Apple 文档](https://developer.apple.com/documentation/coregraphics/kcgdisplayshowduplicatelowresolutionmodes)
