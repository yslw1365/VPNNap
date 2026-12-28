# VPNNap

> 花钱买了 VPN 流量，打算留给 AI 写代码。<br>
> 合上 Mac，AI 睡了。<br>
> 软件更新醒了。

**合盖以后，AI 还要不要继续干活？**

这就是我做 VPNNap 的原因。有时候，我在 Mac 上给 AI 派了个长任务，合上盖子把电脑留在桌上，出门还想用手机看看它跑到哪了。这时候，Mac 得醒着，VPN 也得留着。

另一些时候，AI 早就干完了。我只想合盖走人。万一 Mac 在后台醒来，自动更新、云盘同步全走了 VPN，月底套餐就只剩一句「下月见」。

VPNNap 把这个选择放在 macOS 菜单栏里。合盖前调好两个开关，就能决定这次要不要让 Mac 继续运行、要不要在睡眠时自动断开 VPN。

**[下载 VPNNap 1.1.1 通用版 ZIP](https://github.com/yslw1365/VPNNap/releases/download/v1.1.1/VPNNap-1.1.1-macOS-universal.zip)** · [版本说明与校验值](https://github.com/yslw1365/VPNNap/releases/tag/v1.1.1) · [所有版本](https://github.com/yslw1365/VPNNap/releases)

## 合盖前，选好这两个开关

| 合盖后的安排 | 自动断开 VPN | 合盖保持运行 | 菜单栏 |
| --- | :---: | :---: | :---: |
| **AI 还在跑，给它留网** | 关 | 开 | <img src="docs/ai-running.png" width="48" alt="空心盾牌，实心咖啡杯"> |
| **AI 已收工，省下付费流量** | 开 | 关 | <img src="docs/save-data.png" width="48" alt="实心盾牌，空心咖啡杯"> |

左边的闪电盾管自动断开，右边的咖啡杯管合盖保活。[实心表示开，空心表示关](docs/status-icons.png)。任务跑完后记得手动切换，VPNNap 不知道你的 AI 有没有交作业。

### AI 还在跑，给它留网

关掉「自动断开 VPN」，确认 Clash Verge 已连通、AI 能正常工作。再开启「合盖保持运行」。完成管理员授权，看到「已开启」后，锁屏、合盖。

MacBook 会尝试保持唤醒，让本机的 AI 客户端、终端和远程连接继续运行。VPNNap 不会主动断开代理，也不会替你重连掉线的 VPN。

**合盖和睡着是两回事。** Mac 真正进入系统睡眠后，本地任务通常会暂停。只关自动断开，AI 还是可能一觉睡到你回来。

### AI 已收工，别让自动更新继承它的流量

关闭「合盖保持运行」，打开「自动断开 VPN」。Mac 进入睡眠时，VPNNap 的脚本会尝试关闭 Clash Verge 的系统代理和 TUN。唤醒 5 秒后再关一次，防止客户端把代理重新打开。

这样能减少后台更新和同步误用付费 VPN 流量的机会。需要继续用 AI 时，记得手动重新连接 VPN。

**首次使用要装好下方的睡眠脚本。** 自动断开由系统睡眠触发。如果两项都开着，或其他程序阻止了睡眠，合盖本身不会触发断开。关闭代理后，应用仍可能通过普通网络直连。

## 版本与设备

| 项目 | v1.1.1 · 构建 4 |
| --- | --- |
| 系统 | macOS Sonoma 14.0 或更高版本，不支持 macOS 13 及以下 |
| 芯片 | 同一个通用包包含 Apple 芯片 `arm64` 和 Intel 64 位 `x86_64`，无需选版本 |
| MacBook Air / Pro | 可用两项功能。合盖保活依赖机型与系统电源策略 |
| iMac、Mac mini、Mac Studio、Mac Pro | 可配置睡眠时自动断开。台式机没有合盖场景 |
| iPhone / iPad / Windows | 没有客户端。手机远程访问 Mac 需要另行配置远程工具 |
| 代理客户端 | 脚本按 Clash Verge Rev 编写，未适配其他 VPN 客户端 |

**实测范围**　MacBook Air（M5），macOS 27.2.1，原生与 Rosetta 2 下的 Intel 版本均通过菜单栏自测。电源恢复、低电量退出等使用模拟测试。未在 Intel 真机或 macOS 14 上验证，本次发布测试也未覆盖真实合盖和代理切换。请先用短任务验证，再把一整夜交给它。

## 安装

1. 下载上面的 ZIP，解压后将 `VPNNap.app` 拖入「应用程序」。升级前先退出旧版，退出会结束本次保活。
2. 打开应用，在 Mac 顶部菜单栏找到深灰色胶囊。需要时勾选「登录时启动 VPNNap」。
3. **只想合盖跑任务，到这里就装完了。** 想自动断开代理，请继续配置下方的睡眠脚本。已有同版脚本的 Mac 无需重复安装。

安装包采用本地签名，未经 Apple 公证。若系统提示无法验证开发者，请先核对下载来源和 Release 中的 SHA-256，再参阅 [Apple 的打开应用说明](https://support.apple.com/zh-cn/102445)。请勿关闭系统安全检查。

### 合盖保活的电量和散热

关闭开关、退出 VPNNap，或使用电池且电量降至 **15% 及以下** 时，应用会尝试恢复系统睡眠。

> **请先锁屏，建议接电，并将电脑放在平稳、通风的桌面上。保活期间不要放进包里。** [Apple 散热建议](https://support.apple.com/zh-cn/102336)

### 首次配置自动断开

闪电盾显示的是自动断开开关，无法确认睡眠脚本是否已安装，也不代表 VPN 当前是否连通。**新机器只装 App，即使盾牌亮了，也不会自动断开。**

参考环境为 Clash Verge Rev **2.6.0** 和 SleepWatcher **2.2.1**。安装前请先核对以下设置。

- 网络服务名为 `Wi-Fi`。脚本会关闭该服务的 HTTP、HTTPS 和 SOCKS 代理，可能影响其他代理工具。需要始终通过 VPN 联网的设备请勿启用。
- Clash Verge Rev 的全局快捷键分别为 `⌘U`（系统代理）和 `⌘T`（TUN）。请确认快捷键已生效，否则按键可能发给前台应用。模拟按键可能需要辅助功能权限。
- Mihomo 本地控制套接字路径为 `/tmp/verge/verge-mihomo.sock`。配置不同时，请先检查并调整 [睡眠脚本](hooks/sleep.zsh) 和 [唤醒脚本](hooks/wakeup.zsh)。

安装 [Homebrew](https://brew.sh/zh-cn/) 后，在解压出的 `VPNNap` 文件夹中打开终端，执行以下命令。若已装好 SleepWatcher，可跳过第一条。

```sh
brew install sleepwatcher
zsh hooks/install.zsh && brew services start sleepwatcher
```

如果已有 `~/.sleep` 或 `~/.wakeup`，安装脚本会停止并保留原文件。请先备份、手动合并已有任务，确认后再启动服务。

**怎么确认生效？** 暂时关掉咖啡杯，打开闪电盾，让 Mac 睡眠再唤醒。等几秒，打开「查看运行日志」，对照 Clash Verge 的两个开关检查结果。

## 想让它彻底下班

先关闭两个开关和「登录时启动 VPNNap」，再退出并移除应用。SleepWatcher 独立运行，退出应用后仍会调用脚本。如要卸载，请恢复原有的 `~/.sleep`、`~/.wakeup`，或仅移除 VPNNap 添加的内容。

<details>
<summary>从源码构建与测试</summary>

在项目根目录运行。需要支持两种 Mac 架构的 Swift 6 工具链和 macOS SDK。测试还需要 Python 3 和图形登录会话。

```sh
zsh build.sh
python3 test.py
```

构建生成 `VPNNap.app`。测试使用临时目录和模拟电源命令，不会修改实际代理或睡眠设置。

</details>

## 许可

源码公开，采用 [PolyForm Noncommercial 1.0.0](LICENSE)。**未经另行授权，禁止商业用途。** 可按许可条款用于非商业目的、修改和分享，转发时请保留许可及[版权声明](NOTICE)。
