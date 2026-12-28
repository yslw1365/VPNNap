# VPNNap

[简体中文](README.md) · **English**

I closed my MacBook last night with over 10 GB left on my VPN plan. Plenty to get me through the rest of the month coding with AI.

This morning, my AI assistant couldn't connect. I was out of data. The macOS update had downloaded just fine.

Well, that's a first. I paid for a free macOS update.

**Let VPNNap handle it.** Closing the lid? Keep your AI agent online or save your VPN data for the next job. Your call.

## Download and install

**[Download the universal Mac app (ZIP)](https://github.com/yslw1365/VPNNap/releases/download/v1.1.1/VPNNap-1.1.1-macOS-universal.zip)** · [SHA-256 checksum](https://github.com/yslw1365/VPNNap/releases/download/v1.1.1/VPNNap-1.1.1-macOS-universal.zip.sha256) · [Release notes](https://github.com/yslw1365/VPNNap/releases/tag/v1.1.1)

Unzip the download and drag `VPNNap.app` into **Applications**. The app is ad hoc signed and hasn't been notarized by Apple. See the [installation guide](docs/guide.en.md#install-the-app) before opening it.

The app alone can keep your MacBook awake. **To disconnect automatically, [set up SleepWatcher and the included scripts](docs/guide.en.md#set-up-auto-disconnect)** for Clash Verge Rev.

## How to use it

Click the shield and coffee cup in the menu bar. The app's menus are in Chinese. The **top switch** controls automatic disconnection and the **bottom switch** keeps your Mac awake.

| When you close the lid | Auto-disconnect VPN<br>自动断开 VPN | Keep awake<br>合盖保持运行 | Menu bar |
| --- | :---: | :---: | :---: |
| Keep the AI task running | Off | On | <img src="docs/ai-running.png" width="48" alt="Outlined shield and solid coffee cup"> |
| Task finished? Save VPN data | On | Off | <img src="docs/save-data.png" width="48" alt="Solid shield and outlined coffee cup"> |

Local tasks usually pause when your Mac sleeps. For a long run, check that your VPN is connected, wait for **已开启** (On) beside the bottom switch, then lock your screen and close the lid. **Keep the Mac on a well-ventilated desk and out of your bag while it's awake.**

Switch back manually when the task finishes. VPNNap acts on sleep and wake events. It doesn't monitor your AI agent or reconnect a dropped VPN.

[English guide and menu translations](docs/guide.en.md) · [All four icon states](docs/status-icons.png)

## Version and compatibility

| VPNNap [v1.1.1](https://github.com/yslw1365/VPNNap/releases/tag/v1.1.1) · Build 4 | Support |
| --- | --- |
| System and processor | macOS Sonoma 14.0 or later. One universal build for Apple silicon and 64-bit Intel Macs. |
| MacBook Air and MacBook Pro | Both features. Closed-lid behavior depends on the model and power settings. |
| iMac, Mac mini, Mac Studio and Mac Pro | Auto-disconnect on sleep. |
| VPN client | The scripts target Clash Verge Rev. Other clients would need different scripts. |

The menu bar tests passed on an M5 MacBook Air running macOS 27.2.1, both natively and under Rosetta 2. This release hasn't been tested on Intel hardware or macOS 14. [Test coverage](docs/guide.en.md#test-coverage) · [All releases](https://github.com/yslw1365/VPNNap/releases)

## License

[PolyForm Noncommercial 1.0.0](LICENSE). Commercial use requires separate permission. Include the license and [copyright notice](NOTICE) when sharing copies.
