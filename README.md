# VPNNap

**简体中文** · [English](README.en.md)

昨晚合上 Mac 的时候，VPN 还剩十几个 G。我寻思，平时也就用 AI 写写代码，撑到月底绰绰有余。

今天一早，AI 连不上了。一查，流量用光了，macOS 更新包倒是下好了。

天塌了。用了这么多年 Mac，头一回花钱更新系统。

**让 VPNNap 来搞定！** 合盖后，是给 AI 留网，还是给钱包省钱？你说了算。

## 下载安装

**[下载 Mac 通用版 ZIP](https://github.com/yslw1365/VPNNap/releases/download/v1.2.0/VPNNap-1.2.0-macOS-universal.zip)**　·　[版本说明与 SHA-256 校验值](https://github.com/yslw1365/VPNNap/releases/tag/v1.2.0)

解压后把 `VPNNap.app` 拖进「应用程序」，打开后在菜单栏找闪电盾和咖啡杯。应用未经 Apple 公证，首次打开前请看[安装说明](docs/guide.md#安装应用)。

Codex 自动模式和手动保活只需安装 App。手动开关「自动断开 VPN」还需[配置 SleepWatcher 和睡眠脚本](docs/guide.md#首次配置自动断开)。

## Codex 自动模式

在 Codex 桌面端开启「运行时防止睡眠」，确认 VPN 已连通。点开 VPNNap，打开第三行「Codex 自动模式」并完成管理员授权。等菜单显示**工作中**再锁屏合盖。

Codex 连续空闲 **60 秒**后，合盖的 MacBook 会尝试断开 Clash Verge 的系统代理和 TUN，再请求睡眠。开盖时可选**保留 VPN**（默认）、**仅断开 VPN**或**断开 VPN 并休眠**。

新任务会取消倒计时。VPNNap 只看 Codex 的防睡眠信号，等待输入也可能被视为空闲。[自动模式设置与限制](docs/guide.md#codex-自动模式)

## 手动模式

关闭 Codex 自动模式后，可用前两个开关控制其他任务。

| 合盖后 | 自动断开 VPN | 合盖保持运行 | 菜单栏 |
| --- | :---: | :---: | :---: |
| AI 继续干活，保留 VPN | 关 | 开 | <img src="docs/ai-running.png" width="48" alt="空心盾牌，实心咖啡杯"> |
| AI 已经干完，省点流量 | 开 | 关 | <img src="docs/save-data.png" width="48" alt="实心盾牌，空心咖啡杯"> |

Mac 真正睡着后，本地任务通常会暂停。要让 AI 继续跑，先确认 VPN 已连通，等「合盖保持运行」显示「已开启」再锁屏合盖。**保活期间请保持通风，别把电脑放进包里。**

[使用指南](docs/guide.md)　·　[手动模式的四种图标](docs/status-icons.png)

## 版本与设备支持

| VPNNap [v1.2.0](https://github.com/yslw1365/VPNNap/releases/tag/v1.2.0) · 构建 5 | 支持范围 |
| --- | --- |
| 系统与芯片 | macOS Sonoma 14.0 及以上，Apple 芯片和 Intel 64 位共用一个安装包 |
| MacBook Air / Pro | 支持手动和 Codex 自动模式。保活效果受机型和系统电源策略影响 |
| iMac、Mac mini、Mac Studio、Mac Pro | 可配置睡眠时自动断开。Codex 自动模式需要能读取合盖状态 |
| 代理客户端 | 适配 Clash Verge Rev，未适配其他 VPN 客户端 |

在 M5 MacBook Air（macOS 27.2.1）上通过了原生和 Rosetta 2 菜单栏自测。尚未在 Intel 真机和 macOS 14 上验证。[完整测试范围](docs/guide.md#测试范围)　·　[历史版本](https://github.com/yslw1365/VPNNap/releases)

## 许可

Codex 工作状态的检测思路参考了 [codex-clamshell](https://github.com/llmpolska/codex-clamshell)。

[PolyForm Noncommercial 1.0.0](LICENSE) · 未经另行授权，禁止商用。分享时请保留许可证和[版权声明](NOTICE)。
