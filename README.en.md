# VPNNap

[简体中文](README.md) · **English**

I closed my MacBook last night with over 10 GB left on my VPN plan. Plenty to get me through the rest of the month coding with AI.

This morning, my AI assistant couldn't connect. I was out of data. The macOS update had downloaded just fine.

Well, that's a first. I paid for a free macOS update.

**Let VPNNap handle it.** Closing the lid? Keep your AI agent online or save your VPN data for the next job. Your call.

## Download and install

**[Download the universal Mac app (ZIP)](https://github.com/yslw1365/VPNNap/releases/download/v1.2.0/VPNNap-1.2.0-macOS-universal.zip)** · [SHA-256 checksum](https://github.com/yslw1365/VPNNap/releases/download/v1.2.0/VPNNap-1.2.0-macOS-universal.zip.sha256) · [Release notes](https://github.com/yslw1365/VPNNap/releases/tag/v1.2.0)

Unzip the download and drag `VPNNap.app` into **Applications**. The app is ad hoc signed and hasn't been notarized by Apple. See the [installation guide](docs/guide.en.md#install-the-app) before opening it.

The app alone supports Codex automatic mode and manual keep-awake. The manual auto-disconnect switch also requires [SleepWatcher and the bundled scripts](docs/guide.en.md#set-up-auto-disconnect).

## Codex automatic mode

Enable **Prevent sleep while running** in Codex Desktop and check that your VPN is connected. In VPNNap, turn on the third switch, **Codex 自动模式**, and approve the administrator request. Wait for **工作中** (Working) before locking your screen and closing the lid.

After **60 seconds** of continuous inactivity with the lid closed, VPNNap tries to turn off Clash Verge's system proxy and TUN, then requests sleep. With the lid open, choose **Keep VPN** (default), **Disconnect only**, or **Disconnect and sleep**.

New work cancels the countdown. VPNNap watches the Codex power assertion. Waiting for input can count as idle. [Setup and limitations](docs/guide.en.md#codex-automatic-mode)

## Manual mode

Turn off Codex automatic mode to use the first two switches for any other task. The menu is in Chinese.

| When you close the lid | Auto-disconnect VPN<br>自动断开 VPN | Keep awake<br>合盖保持运行 | Menu bar |
| --- | :---: | :---: | :---: |
| Keep the AI task running | Off | On | <img src="docs/ai-running.png" width="48" alt="Outlined shield and solid coffee cup"> |
| Task finished? Save VPN data | On | Off | <img src="docs/save-data.png" width="48" alt="Solid shield and outlined coffee cup"> |

Local tasks usually pause when your Mac sleeps. For a long run, check that your VPN is connected, wait for **已开启** (On) beside the second switch, then lock your screen and close the lid. **Keep the Mac on a well-ventilated desk and out of your bag while it's awake.**

In manual mode, switch back when your task finishes. VPNNap won't reconnect a dropped VPN.

[English guide and menu translations](docs/guide.en.md) · [Manual mode icons](docs/status-icons.png)

## Version and compatibility

| VPNNap [v1.2.0](https://github.com/yslw1365/VPNNap/releases/tag/v1.2.0) · Build 5 | Support |
| --- | --- |
| System and processor | macOS Sonoma 14.0 or later. One universal build for Apple silicon and 64-bit Intel Macs. |
| MacBook Air and MacBook Pro | Manual and Codex automatic modes. Closed-lid behavior depends on the model and power settings. |
| iMac, Mac mini, Mac Studio and Mac Pro | Auto-disconnect on sleep. Codex automatic mode requires a lid sensor. |
| VPN client | Clash Verge Rev. Other clients are unsupported. |

The menu bar tests passed on an M5 MacBook Air running macOS 27.2.1, both natively and under Rosetta 2. This release hasn't been tested on Intel hardware or macOS 14. [Test coverage](docs/guide.en.md#test-coverage) · [All releases](https://github.com/yslw1365/VPNNap/releases)

## License

The Codex activity detection approach was inspired by [codex-clamshell](https://github.com/llmpolska/codex-clamshell).

[PolyForm Noncommercial 1.0.0](LICENSE). Commercial use requires separate permission. Include the license and [copyright notice](NOTICE) when sharing copies.
