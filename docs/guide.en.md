# VPNNap user guide

[简体中文](guide.md) · **English**

[English README](../README.en.md) · [Releases](https://github.com/yslw1365/VPNNap/releases)

## Install the app

1. Download the [VPNNap v1.2.0 universal ZIP (build 5)](https://github.com/yslw1365/VPNNap/releases/download/v1.2.0/VPNNap-1.2.0-macOS-universal.zip) and its [SHA-256 checksum](https://github.com/yslw1365/VPNNap/releases/download/v1.2.0/VPNNap-1.2.0-macOS-universal.zip.sha256). If you're upgrading, quit the previous version first. Quitting ends the current keep-awake session.
2. To check the download, open Terminal in the folder containing both files. Run `shasum -a 256 -c VPNNap-1.2.0-macOS-universal.zip.sha256`. If the result isn't `OK`, stop and check the download.
3. Unzip the archive and drag `VPNNap.app` to **Applications**. Keep the extracted `VPNNap` folder if you plan to use the manual **自动断开 VPN** switch. It contains the `hooks` scripts.
4. Open VPNNap and click the shield and coffee cup in the menu bar. To launch it at login, select **登录时启动 VPNNap**.

VPNNap uses an ad hoc signature and hasn't been notarized by Apple. If macOS can't verify the developer, check the source of your download and follow [Apple's guidance on opening apps safely](https://support.apple.com/en-us/102445). Leave system security checks enabled.

## Menu translations

The menus, prompts and installer messages are in Chinese. In manual mode, a solid icon means the corresponding switch is on. An outline means it's off.

| Label in the app | Meaning |
| --- | --- |
| 自动断开 VPN | Auto-disconnect VPN on sleep and again after wake (top switch, shield) |
| 合盖保持运行 | Keep the Mac awake with the lid closed (second switch, cup) |
| Codex 自动模式 | Codex automatic mode (third switch) |
| 开盖时任务结束后 | What to do when a task finishes with the lid open |
| 自动管理 / 待命 / 启动中 / 工作中 | Managed automatically / Standing by / Starting / Working |
| 空闲 60s / 断开中 / 检测中 | Idle countdown / Disconnecting / Checking status |
| 已开启 / 已暂停 / 已关闭 | On / Paused / Off |
| 继续授权 / 取消 | Continue to administrator authorization / Cancel |
| 等待授权 / 恢复中 | Waiting for authorization / Restoring normal sleep |
| 外部开启 / 未知 | Another tool has disabled sleep / Could not read the sleep setting |
| 查看运行日志 | Open the activity log |
| 登录时启动 VPNNap | Launch VPNNap at login |
| 退出 VPNNap（结束合盖保活） | Quit VPNNap and end the keep-awake session |

## Keep an AI task running with the lid closed

1. Turn **off** Codex automatic mode and the top switch. Check that Clash Verge is connected and your AI agent can reach its service. VPNNap won't start or reconnect the VPN for you.
2. Turn **on** the second switch. The prompt explains that preventing sleep uses battery power and generates heat. Select **继续授权** (Continue) and approve the administrator request. Wait for **已开启** (On) next to the second switch.
3. Lock your screen, then close the lid. Plug in the Mac if possible and leave it on a stable, well-ventilated surface. **Never put it in a bag while keep-awake is on.** [Apple's temperature guidance](https://support.apple.com/en-us/102336)

Keep-awake temporarily prevents system sleep. VPNNap tries to restore normal sleep when you turn it off, quit the app, or reach **15% battery or less** while running on battery power. Switch back manually when your job finishes.

To check progress from a phone, set up your preferred remote access tool separately. VPNNap runs on the Mac.

## Codex automatic mode

VPNNap keeps your Mac awake while Codex works, then handles the VPN and sleep when the task ends. **No SleepWatcher setup is required.**

1. In the Codex desktop app, enable **Prevent sleep while running** and check that your VPN is connected. Turn off **合盖保持运行** in VPNNap, enable the third switch, **Codex 自动模式**, and approve the administrator request.
2. Start a task in Codex. Wait for VPNNap to change from **待命** (Standing by) to **工作中** (Working) before locking the screen and closing the lid. VPNNap infers activity from the app's sleep prevention signal. A task waiting for input can look idle.
3. Once VPNNap has detected work, it waits for **60 continuous seconds** without that signal. New work cancels the countdown.

If the **lid is closed** when the timer expires, VPNNap tries to disconnect the VPN and requests sleep. With the **lid open**, it follows your selection under **开盖时任务结束后**.

| Lid-open option | When the countdown ends |
| --- | --- |
| 保留 VPN (Keep VPN, default) | Leave proxy settings alone and restore normal sleep settings |
| 仅断开 VPN (Disconnect only) | Try to disconnect and restore normal sleep settings without requesting sleep |
| 断开 VPN 并休眠 (Disconnect and sleep) | Try to disconnect and request sleep even with the display on |

A dot between the shield and cup indicates automatic mode. Automatic mode takes over both manual switches. Turning it off or quitting VPNNap restores their previous settings and keeps your lid-open choice. Enable automatic mode again each time you restart VPNNap.

VPNNap detects activity from the power assertion of the Codex desktop process. It does not read chat messages, monitor CLI jobs or other apps, or connect your VPN for you.

Automatic mode uses the Mihomo `/configs` endpoint in Clash Verge Rev through a local Unix socket owned by your account. It only handles TUN and HTTP, HTTPS and SOCKS proxies on `Wi-Fi` that point to local Mihomo ports. If the interface is unavailable or VPNNap detects another proxy, it skips disconnection and still follows the sleep policy.

**Disconnection can fail or succeed only in part.** Canceling subsequent steps can't undo changes already made. Check **查看运行日志** for the result. Apps may connect directly after the proxy turns off. Leave automatic mode off if all traffic must stay on a VPN.

## Set up auto-disconnect

These steps apply to the manual **自动断开 VPN** switch. The shield shows your preference. It can't tell you whether the scripts are installed or whether the VPN is connected. **This switch requires the sleep and wake scripts.**

The reference setup uses Clash Verge Rev **2.6.0** and SleepWatcher **2.2.1**. Skip installation if the same hooks are already in place.

### Check your proxy settings first

- The scripts turn off the HTTP, HTTPS and SOCKS proxies for the macOS network service named `Wi-Fi`. This may affect other proxy tools. **Apps may connect directly afterward. Leave auto-disconnect off if all traffic must stay on a VPN.**
- In Clash Verge Rev, confirm that the global shortcuts **⌘U** and **⌘T** toggle System Proxy and TUN respectively. If the shortcuts aren't registered, the frontmost app may receive the keystrokes. Simulated keystrokes may require Accessibility permission.
- The scripts expect the Mihomo control socket at `/tmp/verge/verge-mihomo.sock`. If your settings differ, review and adjust both the [sleep script](../hooks/sleep.zsh) and the [wake script](../hooks/wakeup.zsh) before installing.

### Install the hooks

Install [Homebrew](https://brew.sh/) if needed. In Terminal, open the extracted `VPNNap` folder that contains `hooks`. Run these commands as your usual login user, without `sudo`. Skip the first command if SleepWatcher is already installed.

```sh
brew install sleepwatcher
zsh hooks/install.zsh && brew services start sleepwatcher
```

If you see **已安装**, the installer copied both scripts. **检测到** means it found an existing `~/.sleep` or `~/.wakeup` file and stopped before installing either hook. Back up the existing files, merge any tasks you need by hand, then start the service with `brew services start sleepwatcher`.

### Check that it works

Turn off Codex automatic mode and the second switch, then turn on the top switch. Let the Mac sleep, wake it, and wait a few seconds. Choose **查看运行日志** (Open the activity log) and compare the log with the System Proxy and TUN switches in Clash Verge.

The scripts try to turn off System Proxy and TUN at sleep and retry **five seconds after wake** in case Clash Verge restored its settings. Reconnect manually when you need the VPN again.

Closing the lid only triggers the sleep hook if the Mac actually goes to sleep. If you enable both manual switches or another app keeps the Mac awake, auto-disconnect may never run.

## Uninstall

If Codex automatic mode is on, turn it off first. Turn both manual switches off, uncheck **登录时启动 VPNNap**, then quit and remove the app. SleepWatcher runs independently. Restore your original `~/.sleep` and `~/.wakeup` files, or remove only the parts you added for VPNNap.

## Test coverage

- The native `arm64` build and the `x86_64` build under Rosetta 2 passed menu bar tests on an M5 MacBook Air running macOS 27.2.1.
- Automatic mode tests simulate Codex activity and idle periods, new work during the countdown, open and closed lids, and changes to Clash proxies and TUN. Tests also simulate power restoration and low-battery exit.
- The simulations don't physically close the lid, change the actual proxies or put the Mac to sleep. Intel hardware and macOS 14 remain untested. Try a short job on your Mac before relying on it for a long run.

## Build from source

Use a Swift 6 toolchain and macOS SDK that support both Mac architectures. Tests also require Python 3 and a logged-in graphical session. In the root of a source checkout, run the following commands.

```sh
zsh build.sh
python3 test.py
```

The build produces `VPNNap.app`. Tests use a temporary directory, a simulated proxy interface and simulated power commands. They leave your actual proxy and sleep settings alone.
