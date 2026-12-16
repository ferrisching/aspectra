# 可选无头配置指南

[English](HEADLESS.md) | [简体中文](HEADLESS.zh-CN.md)

本指南适用于需要在没有显示器或 HDMI 欺骗器的情况下重启，并自动恢复远程桌面的 Mac。**正常安装 Aspectra 或日常使用远程桌面并不需要执行本指南。**

不要仅因为安装了 Aspectra 就修改磁盘加密或登录安全设置。请根据自己的安全要求选择以下方案。

## 选择方案

### 保留 FileVault

远程桌面软件无法在 FileVault 预启动解锁界面运行，Aspectra 也无法在该阶段创建虚拟屏。HDMI 欺骗器只模拟显示器，不能采集画面或注入键盘鼠标输入。

保留 FileVault 时，重启需采用以下方式之一：

- 在 Mac 旁边使用键盘和显示器输入 FileVault 密码；
- 使用带 HDMI 采集和 USB HID 的硬件 KVM over IP；
- 在没有物理访问或恢复手段时避免重启。

### 允许纯软件无人值守重启

如果完成以下配置，Mac 可以在重启后自动进入用户桌面：

1. 关闭 FileVault；
2. 开启自动登录；
3. 保持远程桌面服务和 Aspectra 自动启动。

> **安全代价**：关闭 FileVault 会解除磁盘加密；自动登录使能物理接触 Mac 的人直接进入所选账户。请只在物理环境可信、接受这些风险时使用。

后续章节描述这套可选配置。

## 1. 关闭 FileVault

1. 打开“系统设置 → 隐私与安全性 → FileVault”。
2. 点击“关闭…”，输入管理员密码，再确认“关闭加密”。
3. 解密期间保持 Mac 通电，不要强制关机，等待解密完成。

验证：

```bash
fdesetup status
```

结果必须为 `FileVault is Off`，不能只是 `Decryption in progress`。

## 2. 开启自动登录

1. 打开“系统设置 → 用户与群组”。
2. 找到“自动登录 / Automatic log in”。
3. 选择远程控制所使用的账户，输入该账户密码。

如果选项为灰色，通常是 FileVault 尚未完全关闭或解密未完成，也可能是设备受到管理策略限制。

检查当前自动登录账户：

```bash
defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser
```

自动登录只影响启动，不会取消锁屏。仍可在“系统设置 → 锁定屏幕”中要求睡眠或屏保后立即输入密码，也可按 **Control + Command + Q** 手动锁屏。

## 3. 检查启动配置

- 在远程桌面软件中启用“随系统启动/开机自启”和“无人值守访问”，设置访问密码，允许远程控制，并保留“屏幕录制”“辅助功能”等系统权限。
- 保持 Aspectra 及其用户 LaunchAgent 已安装，`autoMain` 建议为 `true`。
- 在没有其他显示器的机器上，不要从菜单退出 Aspectra；退出会移除虚拟屏。

检查登录项和 Aspectra：

```bash
osascript -e 'tell application "System Events" to get the name of every login item'
launchctl print "gui/$(id -u)/com.cheng.Aspectra"
```

登录项中应包含你使用的远程桌面软件，Aspectra 应显示 `state = running`。这些检查只能证明配置存在，不能证明完整启动到远程桌面的流程已经通过。

## 4. 设置断电后来电自动开机

图形界面：

1. 打开“系统设置 → 能耗”。
2. 开启“断电后自动开机 / Start up automatically after a power failure”。

也可使用终端（需要管理员密码）：

```bash
sudo pmset -a autorestart 1
```

验证：

```bash
pmset -g | grep autorestart
```

应输出 `autorestart 1`。

此设置用于**异常断电后恢复供电时自动启动**，不代表正常关机后也会自动开机。不要把智能插座直接断电当作日常重启方式。路由器和交换机也必须恢复供电，远程访问才能恢复；可靠性要求较高时建议使用 UPS。

## 5. 评估 MacBook 合盖使用（实验性）

MacBook 硬件及合盖使用尚未经过实机验证。Aspectra 不会阻止系统睡眠，也不能改变合盖后的系统行为。

macOS 合盖后的行为取决于机型和环境。可能需要连接电源以及外接键盘或鼠标，某些配置可能还需要物理显示器才能保持唤醒。不能假设虚拟屏一定可以替代这一要求。

依赖合盖远程使用前，请完成以下检查：

1. 连接电源并确保散热良好。
2. 确认远程桌面服务会随登录启动。
3. 检查“系统设置 → 能耗”。不要为了使用 Aspectra 而全局关闭睡眠；如确需调整，应只针对电源适配器场景，并在不再需要时恢复。
4. 修改电源设置前，先使用 `pmset -g custom` 查看当前配置。
5. 分别测试刚合盖时、长时间静置后、重新开盖后、冷重启后以及恢复供电后的远程连接。

不要仅为了合盖使用而关闭 FileVault 或开启自动登录。只有确实需要无人值守启动时，才按前面的说明配置。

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
## 6. 做真实重启验收

**开发机验证状态**：正常冷重启后的自动登录、LaunchAgent 启动、虚拟屏创建和远程桌面重连均已验证通过；受控断电恢复也已验证，恢复供电后 Mac 自动启动并恢复远程连接。

以上配置本身并不能证明完整流程已在你的机器上通过。依赖无人值守使用前，请完成以下验收：

1. 保存工作，并确认远程无法恢复时有现场恢复手段。
2. 正常重启。
3. 等待自动登录后约 1–2 分钟。
4. 使用远程桌面客户端连接。
5. 验证 `Aspectra` 虚拟屏、预期分辨率、HiDPI backing 和主屏状态。
6. 如果连接失败，检查 `pgrep -fl Aspectra`、`system_profiler SPDisplaysDataType` 以及远程桌面服务状态。

只有完成该测试，才能把这套配置视为已验证可用于无人值守场景。如需额外做受控断电测试，必须先在具备数据丢失恢复条件时进行。
