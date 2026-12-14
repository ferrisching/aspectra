# Aspectra 1.0.0

[English](RELEASE_NOTES.md) | [简体中文](RELEASE_NOTES.zh-CN.md)

macOS 菜单栏工具：创建任意比例、全部 HiDPI（2x）的虚拟显示器，供远程桌面软件使用。

## 功能

- 任意长宽比（限制在 1:2 ～ 3.6:1，避免细长条）
- 全部档位 HiDPI；自定义分辨率也会校验 HiDPI
- 最小 800×600，最大 4K 级：
  - 3840×2160（4K UHD）
  - 3840×2400（4K 16:10）
  - 2160×3840（4K 竖屏）
  - 2880×2880（方形）
- 菜单栏切档 + `aspectra://` URL scheme + 登录自启
- 虚拟屏可自动设为主屏，供远控软件默认抓取
- 菜单默认英文、可切换简体中文；菜单栏分辨率文字可配置显示或隐藏

## 安装

1. 下载 `Aspectra-1.0.0.dmg`；
2. 双击 `Install.command`（第一次可能需要在右键菜单里选“打开”）；
3. 安装到 `~/Applications/Aspectra.app`，并创建用户级 LaunchAgent；
4. 卸载：双击 DMG 里的 `Uninstall.command`。

ZIP 版内容相同，解压后运行 `Install.command`。

## 系统要求

- macOS 14 或更高；开发和实测环境为 macOS 27.2.1 / Apple M6。
- 使用 CoreGraphics 私有 API `CGVirtualDisplay` 创建虚拟屏，未上架 App Store。
- 目前仅在 Apple Silicon（macOS 27.2.1）完成文中所列验证；Intel 和更早的 macOS 未验证，不表示已支持整个 macOS 14+ 范围。
- 菜单默认使用英文，可在 Language / 语言 中切换为简体中文；菜单栏默认显示分辨率，也可关闭后仅显示图标。

## 已知限制

- App 为 ad-hoc 签名，未做 Developer ID 签名/公证；从网络下载后首次打开可能被 Gatekeeper 拦截。请仅在信任来源时右键 App → 打开；高级隔离属性处理方法见 `INSTALL.zh-CN.txt`。
- 4K 档位 backing 约 3300 万～3700 万像素，远控软件编码压力较大；日常远控建议 1680×1050 ～ 2560×1440。
- 依赖私有 API，macOS 大版本升级后可能需要重新适配。
- 退出 Aspectra 或注销会移除虚拟屏。
- 开发机已验证正常冷重启和受控断电恢复，均可自动启动、创建虚拟屏并恢复远程连接。无人值守高级配置见 `docs/HEADLESS.zh-CN.md`，并非安装必需步骤。

## 校验

```bash
grep 'Aspectra-1.0.0.dmg$' SHA256SUMS-1.0.0.txt | shasum -a 256 -c -
```

该校验文件同时列出 DMG 和 ZIP；以上命令只校验已下载的 DMG，不要求同时下载 ZIP。
