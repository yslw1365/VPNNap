# VPNNap user guide

[简体中文](guide.md) · **English**

[English README](../README.en.md) · [Releases](https://github.com/yslw1365/VPNNap/releases)

## Install the app

1. Download the [universal ZIP](https://github.com/yslw1365/VPNNap/releases/download/v1.1.1/VPNNap-1.1.1-macOS-universal.zip) and its [SHA-256 checksum](https://github.com/yslw1365/VPNNap/releases/download/v1.1.1/VPNNap-1.1.1-macOS-universal.zip.sha256). If you're upgrading, quit the previous version first. Quitting ends the current keep-awake session.
2. To check the download, open Terminal in the folder containing both files. Run `shasum -a 256 -c VPNNap-1.1.1-macOS-universal.zip.sha256`. If the result isn't `OK`, stop and check the download.
3. Unzip the archive and drag `VPNNap.app` to **Applications**. Keep the extracted `VPNNap` folder if you plan to use auto-disconnect. It contains the `hooks` scripts.
4. Open VPNNap and click the shield and coffee cup in the menu bar. To launch it at login, select **登录时启动 VPNNap**.

VPNNap uses an ad hoc signature and hasn't been notarized by Apple. If macOS can't verify the developer, check the source of your download and follow [Apple's guidance on opening apps safely](https://support.apple.com/en-us/102445). Leave system security checks enabled.

## Menu translations

The menus, prompts and installer messages in v1.1.1 are in Chinese. A solid icon means the corresponding switch is on. An outline means it's off.

| Label in the app | Meaning |
| --- | --- |
| 自动断开 VPN | Auto-disconnect VPN on sleep and again after wake (top switch, shield) |
| 合盖保持运行 | Keep the Mac awake with the lid closed (bottom switch, cup) |
| 已开启 / 已暂停 / 已关闭 | On / Paused / Off |
| 继续授权 / 取消 | Continue to administrator authorization / Cancel |
| 等待授权 / 恢复中 | Waiting for authorization / Restoring normal sleep |
| 外部开启 / 未知 | Another tool has disabled sleep / Could not read the sleep setting |
| 查看运行日志 | Open the activity log |
| 登录时启动 VPNNap | Launch VPNNap at login |
| 退出 VPNNap（结束合盖保活） | Quit VPNNap and end the keep-awake session |

## Keep an AI task running with the lid closed

1. Turn **off** the top switch. Check that Clash Verge is connected and your AI agent can reach its service. VPNNap won't start or reconnect the VPN for you.
2. Turn **on** the bottom switch. The prompt explains that preventing sleep uses battery power and generates heat. Select **继续授权** (Continue) and approve the administrator request. Wait for **已开启** (On) next to the bottom switch.
3. Lock your screen, then close the lid. Plug in the Mac if possible and leave it on a stable, well-ventilated surface. **Never put it in a bag while keep-awake is on.** [Apple's temperature guidance](https://support.apple.com/en-us/102336)

Keep-awake temporarily prevents system sleep. VPNNap tries to restore normal sleep when you turn it off, quit the app, or reach **15% battery or less** while running on battery power. Switch back manually when your job finishes.

To check progress from a phone, set up your preferred remote access tool separately. VPNNap runs on the Mac.

## Set up auto-disconnect

The shield shows your preference. It can't tell you whether the scripts are installed or whether the VPN is connected. **The app alone cannot disconnect Clash Verge.**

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

Turn the bottom switch off and the top switch on. Let the Mac sleep, wake it, and wait a few seconds. Choose **查看运行日志** (Open the activity log) and compare the log with the System Proxy and TUN switches in Clash Verge.

The scripts try to turn off System Proxy and TUN at sleep and retry **five seconds after wake** in case Clash Verge restored its settings. Reconnect manually when you need the VPN again.

Closing the lid only triggers the sleep hook if the Mac actually goes to sleep. If you enable both switches or another app keeps the Mac awake, auto-disconnect may never run.

## Uninstall

Turn both switches off, uncheck **登录时启动 VPNNap**, then quit and remove the app. SleepWatcher runs independently. Restore your original `~/.sleep` and `~/.wakeup` files, or remove only the parts you added for VPNNap.

## Test coverage

- The native `arm64` build and the `x86_64` build under Rosetta 2 passed menu bar tests on an M5 MacBook Air running macOS 27.2.1.
- The tests simulated power restoration and low-battery exit. Release testing for v1.1.1 didn't cover physical lid closure, real proxy changes, Intel hardware or macOS 14. Try a short job on your Mac before relying on it for a long run.

## Build from source

Use a Swift 6 toolchain and macOS SDK that support both Mac architectures. Tests also require Python 3 and a logged-in graphical session. In the root of a source checkout, run the following commands.

```sh
zsh build.sh
python3 test.py
```

The build produces `VPNNap.app`. Tests use a temporary directory and simulated power commands. They leave your actual proxy and sleep settings alone.
