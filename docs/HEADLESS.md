# Optional Headless Configuration

[English](HEADLESS.md) | [简体中文](HEADLESS.zh-CN.md)

This guide is for Macs that must reboot without a monitor or HDMI dummy plug and return to a remote desktop. **It is not required for normal Aspectra installation or ordinary remote-desktop use.**

Do not change disk-encryption or login security settings solely because you installed Aspectra. Choose one of the following approaches based on your security requirements.

## Choose an Approach

### Keep FileVault enabled

Remote desktop software cannot run at the FileVault preboot unlock screen, and Aspectra cannot create a display there. An HDMI dummy plug only emulates a monitor; it does not capture video or inject keyboard/mouse input.

To reboot in this configuration, use one of these methods:

- Enter the FileVault password locally with a keyboard and display;
- Use a hardware KVM over IP device with HDMI capture and USB HID;
- Avoid rebooting when you have no physical access or recovery path.

### Allow unattended software-only reboots

A Mac can automatically enter a user desktop after reboot if you:

1. Disable FileVault;
2. Enable automatic login;
3. Keep the remote desktop service and Aspectra configured to start automatically.

> **Security tradeoff:** disabling FileVault removes disk encryption. Automatic login lets anyone with physical access to the Mac enter the selected account. Use this only in a trusted physical environment where you accept those risks.

The remaining sections describe that optional configuration.

## 1. Disable FileVault

1. Open **System Settings → Privacy & Security → FileVault**.
2. Choose **Turn Off**, enter the administrator password, and confirm **Turn Off Encryption**.
3. Keep the Mac powered on during decryption and wait for completion. Do not force a shutdown.

Verify:

```bash
fdesetup status
```

The result must be `FileVault is Off`, not merely `Decryption in progress`.

## 2. Enable Automatic Login

1. Open **System Settings → Users & Groups**.
2. Find **Automatic log in**.
3. Select the account used for remote control and enter its password.

If the option is unavailable, FileVault usually has not finished turning off or decrypting. A device management profile can also prevent automatic login.

Check the configured account:

```bash
defaults read /Library/Preferences/com.apple.loginwindow autoLoginUser
```

Automatic login affects only startup. It does not disable screen locking. You can still require a password immediately after sleep or screen saver in **System Settings → Lock Screen**, and lock manually with **Control + Command + Q**.

## 3. Verify Startup Configuration

- In your remote desktop software, enable **start with system/login** and **unattended access**, set an access password, allow remote control, and retain **Screen Recording** and **Accessibility** permissions.
- Keep Aspectra installed with its per-user LaunchAgent. `autoMain` should normally be `true`.
- Do not use the menu’s Quit action on a machine with no other display; quitting removes the virtual display.

Check login items and Aspectra:

```bash
osascript -e 'tell application "System Events" to get the name of every login item'
launchctl print "gui/$(id -u)/com.cheng.Aspectra"
```

The login items should include your remote desktop software, and Aspectra should report `state = running`. These checks confirm configuration, not the complete boot-to-remote workflow.

## 4. Start Automatically When Power Is Restored

In the graphical interface:

1. Open **System Settings → Energy**.
2. Enable **Start up automatically after a power failure**.

Or use Terminal (administrator password required):

```bash
sudo pmset -a autorestart 1
```

Verify:

```bash
pmset -g | grep autorestart
```

The output should be `autorestart 1`.

This setting applies to **unexpected power loss followed by power restoration**. It does not power on the Mac after a normal shutdown. Do not use a smart plug to cut power as a routine reboot method. Routers and switches must also recover before remote access can return. Use a UPS where reliability matters.

## 5. Evaluate MacBook Clamshell Use (Experimental)

MacBook hardware and clamshell operation have not been validated. Aspectra does not prevent sleep or override lid-close behavior.

macOS closed-display behavior depends on the model and environment. A power adapter and external keyboard or mouse may be required, and some configurations may require a physical display to remain awake. A virtual display must not be assumed to replace that requirement.

Before unattended clamshell use:

1. Connect power and ensure ventilation.
2. Confirm that the remote desktop service starts at login.
3. Review **System Settings → Energy**. Do not globally disable sleep merely to use Aspectra; any change should be limited to the power-adapter scenario and restored if it is no longer needed.
4. Inspect current power settings with `pmset -g custom` before making changes.
5. Test remote access immediately after closing the lid, after a longer sleep interval, after reopening the lid, after a cold reboot, and after power restoration.

Do not disable FileVault or enable automatic login solely for clamshell use. Those settings belong only to the unattended-startup scenario described earlier.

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
## 6. Perform a Real Reboot Acceptance Test

**Development-machine status:** a normal cold reboot with automatic login, LaunchAgent startup, virtual-display creation, and remote-desktop reconnection has been validated. Controlled power-loss recovery has also been validated: after power was restored, the Mac started automatically and remote access returned.

The configuration above has not, by itself, proven the complete workflow on your machine. Before relying on it:

1. Save your work and confirm that physical recovery is available if remote access does not return.
2. Reboot normally.
3. Wait about 1–2 minutes after automatic login.
4. Connect with the remote desktop client.
5. Verify the `Aspectra` virtual display, expected resolution, HiDPI backing, and main-display behavior.
6. If the connection fails, inspect `pgrep -fl Aspectra`, `system_profiler SPDisplaysDataType`, and the remote desktop service status.

Only after this test should the configuration be considered validated for unattended use. A separate controlled power-loss test is optional and should be attempted only when data-loss recovery is available.
